import 'dart:async';
import '../../core/design/app_theme.dart';
import '../../core/design/owner_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/pagination/paged_controller.dart';
import '../../core/widgets/feedback.dart';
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
  int? selectedId;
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
          preview: photoImage(photo, height: 236),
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

  Widget options(PlacePhoto photo) => PopupMenuButton<String>(
    enabled: !busy && editable,
    onSelected: (value) => act(photo, value),
    itemBuilder: (context) => [
      PopupMenuItem(value: 'edit', child: Text(context.l10n.altText)),
      if (!photo.isCover)
        PopupMenuItem(value: 'cover', child: Text(context.l10n.setCover)),
      PopupMenuItem(value: 'up', child: Text(context.l10n.moveUp)),
      PopupMenuItem(value: 'down', child: Text(context.l10n.moveDown)),
      PopupMenuItem(value: 'delete', child: Text(context.l10n.delete)),
    ],
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        context.l10n.photoOptions,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ),
  );

  Widget photoImage(PlacePhoto photo, {double? height}) => Image.network(
    ref.read(ownerRepositoryProvider).photoUrl(photo),
    height: height,
    width: double.infinity,
    fit: BoxFit.cover,
    semanticLabel: photo.altText.isEmpty ? context.l10n.photos : photo.altText,
    errorBuilder: (_, _, _) => SizedBox(
      height: height,
      child: Center(child: Text(context.l10n.imageUnavailable)),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: photos,
    builder: (context, _) {
      final selected =
          photos.items.where((photo) => photo.id == selectedId).firstOrNull ??
          photos.items.where((photo) => photo.isCover).firstOrNull ??
          photos.items.firstOrNull;
      return PlacePage(
        title: context.l10n.photoStudio,
        subtitle: '${widget.place.name} · ${context.l10n.photoGallery}',
        footer: editable
            ? FilledButton(
                onPressed: busy ? null : pick,
                child: Text(context.l10n.addPhoto),
              )
            : null,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.photoStudioHeadline,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              if (photos.loading && selected == null)
                Semantics(
                  label: context.l10n.loading,
                  liveRegion: true,
                  child: const Shimmer(child: SkeletonBlock(236, radius: 18)),
                )
              else if (selected != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Column(
                    children: [
                      photoImage(selected, height: 236),
                      OwnerSurface(
                        color: AppColors.ink,
                        radius: 0,
                        border: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              selected.isCover
                                  ? context.l10n.cover
                                  : context.l10n.photos,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              selected.altText.isNotEmpty
                                  ? selected.altText
                                  : context.l10n.coverDescription,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                OwnerSurface(
                  color: AppColors.soft,
                  border: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 48,
                  ),
                  child: Text(
                    context.l10n.noSelectedPhoto,
                    textAlign: TextAlign.center,
                  ),
                ),
              if (editable && selected != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy ? null : () => act(selected, 'edit'),
                        child: Text(
                          context.l10n.altText,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy || selected.isCover
                            ? null
                            : () => act(selected, 'cover'),
                        child: Text(
                          context.l10n.setCover,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: AppColors.line),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: options(selected),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              Text(
                context.l10n.photoGallery,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 100,
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is ScrollUpdateNotification &&
                        notification.metrics.extentAfter < 160 &&
                        photos.error == null) {
                      photos.loadMore();
                    }
                    return false;
                  },
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount:
                        photos.items.length +
                        (editable ? 1 : 0) +
                        (photos.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      if (index < photos.items.length) {
                        final photo = photos.items[index];
                        return InkWell(
                          onTap: () => setState(() => selectedId = photo.id),
                          child: Container(
                            width: 116,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected?.id == photo.id
                                    ? AppColors.brand
                                    : AppColors.line,
                                width: 2,
                              ),
                            ),
                            child: photoImage(photo, height: 100),
                          ),
                        );
                      }
                      if (editable && index == photos.items.length) {
                        return SizedBox(
                          width: 88,
                          child: OutlinedButton(
                            onPressed: busy ? null : pick,
                            child: const Text(
                              '+',
                              style: TextStyle(fontSize: 26),
                            ),
                          ),
                        );
                      }
                      if (photos.loading) {
                        return Semantics(
                          label: context.l10n.loading,
                          child: const Shimmer(
                            child: SkeletonBlock(100, width: 88),
                          ),
                        );
                      }
                      return SizedBox(
                        width: 88,
                        child: TextButton(
                          onPressed: photos.loadMore,
                          child: Text(context.l10n.loadMore),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.photoHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (editable)
                TextButton.icon(
                  onPressed: busy ? null : () => pick(camera: true),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: Text(context.l10n.camera),
                ),
              if (editable)
                TextButton(
                  onPressed: busy ? null : pick,
                  child: Text(context.l10n.photoLibrary),
                ),
              if (progress != null) ...[
                Text(context.l10n.uploading),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress! >= 1 ? null : progress,
                ),
              ],
              if (error != null) ...[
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
              if (photos.error != null)
                StatusView(
                  message: failureMessage(context, photos.error),
                  onRetry: photos.loadMore,
                ),
            ],
          ),
        ),
      );
    },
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
