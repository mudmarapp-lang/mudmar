import 'package:flutter/foundation.dart';
import 'page.dart';

class PagedController<T> extends ChangeNotifier {
  PagedController({
    required this.loadPage,
    required this.idOf,
    PageQuery? query,
  }) : _query = query ?? PageQuery();
  final Future<Page<T>> Function(PageQuery) loadPage;
  final Object Function(T) idOf;
  PageQuery _query;
  List<T> _items = [];
  List<T> get items => List.unmodifiable(_items);
  bool loading = false;
  bool hasMore = true;
  Object? error;
  int? total;
  int _nextPage = 1;
  int _generation = 0;
  bool _disposed = false;

  Future<void> refresh({PageQuery? query}) async {
    if (_disposed) return;
    reset(query: query);
    await loadMore();
  }

  void reset({PageQuery? query}) {
    if (_disposed) return;
    _generation++;
    _query = query ?? _query.atPage(1);
    _items = [];
    total = null;
    _nextPage = 1;
    hasMore = true;
    loading = false;
    error = null;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_disposed || loading || !hasMore) return;
    final generation = _generation;
    final requestedPage = _nextPage;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await loadPage(_query.atPage(requestedPage));
      if (_disposed || generation != _generation) return;
      if (result.currentPage != requestedPage) {
        throw const FormatException('Unexpected response page.');
      }
      final unique = <Object, T>{for (final item in _items) idOf(item): item};
      for (final item in result.items) {
        unique[idOf(item)] = item;
      }
      _items = unique.values.toList();
      total = result.total;
      _nextPage = result.currentPage + 1;
      hasMore = result.hasMore;
    } catch (failure) {
      if (_disposed || generation != _generation) return;
      error = failure;
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
