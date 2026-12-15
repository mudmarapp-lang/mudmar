import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_owner/core/pagination/page.dart';
import 'package:mudmar_owner/core/pagination/paged_controller.dart';

Page<int> result(List<int> items, int page, int last) => Page(
  items: items,
  currentPage: page,
  lastPage: last,
  perPage: 25,
  total: 50,
);

void main() {
  test(
    'only loads requested pages, retains filters, deduplicates, stops at end',
    () async {
      final requests = <PageQuery>[];
      final controller = PagedController<int>(
        idOf: (id) => id,
        query: PageQuery(filters: {'search': 'court', 'sort': 'name'}),
        loadPage: (query) async {
          requests.add(query);
          return result(query.page == 1 ? [1, 2] : [2, 3], query.page, 2);
        },
      );
      addTearDown(controller.dispose);
      await controller.refresh();
      expect(requests.length, 1);
      await controller.loadMore();
      await controller.loadMore();
      expect(requests.map((q) => q.page), [1, 2]);
      expect(requests.last.filters, {'search': 'court', 'sort': 'name'});
      expect(controller.items, [1, 2, 3]);
    },
  );
  test(
    'refresh ignores stale in-flight responses and duplicate requests',
    () async {
      final old = Completer<Page<int>>();
      final current = Completer<Page<int>>();
      var calls = 0;
      final controller = PagedController<int>(
        idOf: (id) => id,
        loadPage: (_) {
          calls++;
          return calls == 1 ? old.future : current.future;
        },
      );
      addTearDown(controller.dispose);
      final first = controller.refresh();
      await controller.loadMore();
      expect(calls, 1);
      final second = controller.refresh(
        query: PageQuery(filters: {'search': 'new'}),
      );
      current.complete(result([8], 1, 1));
      await second;
      old.complete(result([1], 1, 5));
      await first;
      expect(controller.items, [8]);
      expect(controller.hasMore, isFalse);
    },
  );
  test('load-more failures keep items and retry the same page', () async {
    var fail = true;
    final requests = <int>[];
    final controller = PagedController<int>(
      idOf: (id) => id,
      loadPage: (query) async {
        requests.add(query.page);
        if (query.page == 2 && fail) throw StateError('offline');
        return result([query.page], query.page, 2);
      },
    );
    addTearDown(controller.dispose);
    await controller.refresh();
    await controller.loadMore();
    expect(controller.items, [1]);
    expect(controller.error, isNotNull);
    fail = false;
    await controller.loadMore();
    expect(requests, [1, 2, 2]);
    expect(controller.items, [1, 2]);
    expect(controller.error, isNull);
  });
  test('disposed controller ignores late results', () async {
    final pending = Completer<Page<int>>();
    final controller = PagedController<int>(
      idOf: (id) => id,
      loadPage: (_) => pending.future,
    );
    final loading = controller.refresh();
    controller.dispose();
    pending.complete(result([1], 1, 1));
    await loading;
    expect(controller.items, isEmpty);
  });
}
