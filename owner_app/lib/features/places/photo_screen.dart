import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/pagination/paged_controller.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/paged_list.dart';
import '../../l10n/localization.dart';
import '../owner/data/owner_models.dart';
import 'place_screens.dart';
import 'place_services.dart';
import 'place_widgets.dart';

class PhotosScreen extends ConsumerStatefulWidget {
  const PhotosScreen({super.key, required this.place, this.preview = false});
  final OwnerPlace place;
  final bool preview;
  @override
  ConsumerState<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends ConsumerState<PhotosScreen> {
  late final PagedController<PlacePhoto> photos;
  bool busy = false;
  double? progress;
  Object? error;
  UploadPhoto? pending;
  int get org => ref.read(ownerContextProvider).organization!.id;
  bool get editable =>
      !widget.preview && ref.read(ownerContextProvider).allows('places.manage');
  @override
  void initState() {
    super.initState();
    final organization = org;
    photos = PagedController(
      loadPage: (query) => ref
          .read(ownerRepositoryProvider)
          .photos(organization, widget.place.id, query),
      idOf: (image) => image.id,
    );
    unawaited(photos.refresh());
  }

  @override
  void dispose() {
    photos.dispose();
    super.dispose();
  }

  Future<void> pick({bool camera = false}) async {
    if (busy) return;
    final finishNative = ref.read(ownerContextProvider).deferNativeResume();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final picked = await ref.read(photoPickerProvider).pick(camera: camera);
      if (!mounted) return;
      if (picked != null) {
        pending = picked;
        await upload();
      }
    } catch (failure) {
      if (mounted) {
        setState(
          () => error = failure is FormatException
              ? context.l10n.invalidPhoto
              : context.l10n.unableToLoad,
        );
      }
    } finally {
      finishNative();
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> upload() async {
    final file = pending;
    if (file == null) return;
    setState(() {
      busy = true;
      progress = 0;
      error = null;
    });
    try {
      await ref.read(ownerRepositoryProvider).uploadPhoto(
        org,
        widget.place.id,
        file.bytes,
        file.filename,
        (value) {
          if (mounted) setState(() => progress = value);
        },
      );
      if (!mounted) return;
      pending = null;
      ref.read(placeChangesProvider.notifier).changed();
      await photos.refresh();
    } catch (failure) {
      if (mounted) {
        setState(() => error = context.l10n.uploadFailed);
        await photos.refresh();
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          progress = null;
        });
      }
    }
  }

  Future<void> act(PlacePhoto photo, String action) async {
    if (busy) return;
    if (action == 'delete' &&
        !await confirmAction(
          context,
          title: context.l10n.delete,
          message: photo.isCover
              ? context.l10n.photoDeleteCover
              : context.l10n.deleteBody,
        )) {
      return;
    }
    if (!mounted) return;
    if (action == 'edit') {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _PhotoEditor(place: widget.place, photo: photo),
      );
      if (mounted) await photos.refresh();
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repository = ref.read(ownerRepositoryProvider);
      switch (action) {
        case 'cover':
          await repository.updatePhoto(org, widget.place.id, photo.id, {
            'is_cover': true,
          });
        case 'delete':
          await repository.deletePhoto(org, widget.place.id, photo.id);
        case 'up' || 'down':
          await repository.movePhoto(org, widget.place.id, photo.id, action);
      }
      if (mounted) {
        ref.read(placeChangesProvider.notifier).changed();
        await photos.refresh();
      }
    } catch (failure) {
      if (mounted) setState(() => error = failure);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PlacePage(
    title: context.l10n.photos,
    child: Column(
      children: [
        if (editable)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : pick,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(context.l10n.photoLibrary),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : () => pick(camera: true),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(context.l10n.camera),
                ),
              ],
            ),
          ),
        if (progress != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(context.l10n.uploading),
                LinearProgressIndicator(
                  value: progress! >= 1 ? null : progress,
                ),
              ],
            ),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  error is String
                      ? error as String
                      : failureMessage(context, error),
                ),
                if (pending != null && editable)
                  TextButton(
                    onPressed: busy ? null : upload,
                    child: Text(context.l10n.retry),
                  ),
              ],
            ),
          ),
        Expanded(
          child: PagedList<PlacePhoto>(
            controller: photos,
            emptyMessage: context.l10n.noPhotos,
            itemBuilder: (context, photo) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.network(
                    ref.read(ownerRepositoryProvider).photoUrl(photo),
                    height: 190,
                    fit: BoxFit.cover,
                    semanticLabel: photo.altText.isEmpty
                        ? context.l10n.photos
                        : photo.altText,
                    errorBuilder: (_, _, _) => SizedBox(
                      height: 100,
                      child: Center(child: Text(context.l10n.imageUnavailable)),
                    ),
                  ),
                  ListTile(
                    title: Text(
                      photo.altText.isEmpty
                          ? context.l10n.photos
                          : photo.altText,
                    ),
                    subtitle: photo.isCover ? Text(context.l10n.cover) : null,
                    trailing: editable
                        ? PopupMenuButton<String>(
                            enabled: !busy,
                            onSelected: (value) => act(photo, value),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text(context.l10n.altText),
                              ),
                              if (!photo.isCover)
                                PopupMenuItem(
                                  value: 'cover',
                                  child: Text(context.l10n.setCover),
                                ),
                              PopupMenuItem(
                                value: 'up',
                                child: Text(context.l10n.moveUp),
                              ),
                              PopupMenuItem(
                                value: 'down',
                                child: Text(context.l10n.moveDown),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(context.l10n.delete),
                              ),
                            ],
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _PhotoEditor extends ConsumerStatefulWidget {
  const _PhotoEditor({required this.place, required this.photo});
  final OwnerPlace place;
  final PlacePhoto photo;
  @override
  ConsumerState<_PhotoEditor> createState() => _PhotoEditorState();
}

class _PhotoEditorState extends ConsumerState<_PhotoEditor> {
  late final alt = TextEditingController(text: widget.photo.altText);
  late bool cover = widget.photo.isCover;
  bool busy = false;
  Object? error;
  @override
  void dispose() {
    alt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.altText),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: alt,
            enabled: !busy,
            maxLength: 255,
            decoration: InputDecoration(labelText: context.l10n.altText),
          ),
          CheckboxListTile(
            value: cover,
            title: Text(context.l10n.cover),
            onChanged: busy ? null : (value) => setState(() => cover = value!),
          ),
          if (error != null) Text(failureMessage(context, error)),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      TextButton(
        onPressed: busy
            ? null
            : () async {
                setState(() {
                  busy = true;
                  error = null;
                });
                try {
                  await ref.read(ownerRepositoryProvider).updatePhoto(
                    ref.read(ownerContextProvider).organization!.id,
                    widget.place.id,
                    widget.photo.id,
                    {'alt_text': alt.text.trim(), 'is_cover': cover},
                  );
                  if (context.mounted) {
                    ref.read(placeChangesProvider.notifier).changed();
                    Navigator.pop(context);
                  }
                } catch (failure) {
                  if (mounted) setState(() => error = failure);
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: Text(context.l10n.save),
      ),
    ],
  );
}
