import 'dart:async';
import 'package:flutter/material.dart' hide Page;
import '../../l10n/localization.dart';
import '../pagination/page.dart';
import '../pagination/paged_controller.dart';
import 'paged_list.dart';

/// Selection is independent of which page is visible. The caller owns the
/// selected entity/ID, so paging or changing search never downloads all records.
Future<T?> showPagedSelector<T>(
  BuildContext context, {
  required String title,
  required Future<Page<T>> Function(PageQuery) loadPage,
  required Object Function(T) idOf,
  required String Function(T) labelOf,
  Object? selectedId,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _Selector(
    title: title,
    loadPage: loadPage,
    idOf: idOf,
    labelOf: labelOf,
    selectedId: selectedId,
  ),
);

class _Selector<T> extends StatefulWidget {
  const _Selector({
    required this.title,
    required this.loadPage,
    required this.idOf,
    required this.labelOf,
    this.selectedId,
  });
  final String title;
  final Future<Page<T>> Function(PageQuery) loadPage;
  final Object Function(T) idOf;
  final String Function(T) labelOf;
  final Object? selectedId;
  @override
  State<_Selector<T>> createState() => _SelectorState<T>();
}

class _SelectorState<T> extends State<_Selector<T>> {
  late final PagedController<T> controller;
  Timer? debounce;
  @override
  void initState() {
    super.initState();
    controller = PagedController(loadPage: widget.loadPage, idOf: widget.idOf);
    unawaited(controller.refresh());
  }

  @override
  void dispose() {
    debounce?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .75,
      child: Column(
        children: [
          ListTile(
            title: Text(widget.title),
            trailing: IconButton(
              tooltip: context.l10n.cancel,
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              maxLength: 100,
              decoration: InputDecoration(labelText: context.l10n.search),
              onChanged: (value) {
                debounce?.cancel();
                debounce = Timer(
                  const Duration(milliseconds: 300),
                  () => controller.refresh(
                    query: PageQuery(
                      filters: {
                        if (value.trim().isNotEmpty) 'search': value.trim(),
                      },
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: PagedList<T>(
              controller: controller,
              itemBuilder: (context, item) => ListTile(
                title: Text(widget.labelOf(item)),
                selected: widget.idOf(item) == widget.selectedId,
                trailing: widget.idOf(item) == widget.selectedId
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.pop(context, item),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
