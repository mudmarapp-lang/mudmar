import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:mudmar_owner/core/pagination/page.dart';
import 'package:mudmar_owner/core/widgets/paged_selector.dart';
import 'package:mudmar_owner/l10n/localization.dart';

void main() {
  testWidgets(
    'selector loads on demand, preserves selection, and searches on the server',
    (tester) async {
      final requests = <PageQuery>[];
      int? selected;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  selected = await showPagedSelector<int>(
                    context,
                    title: 'Choose',
                    selectedId: 2,
                    idOf: (id) => id,
                    labelOf: (id) => 'Item $id',
                    loadPage: (query) async {
                      requests.add(query);
                      return Page(
                        items: query.filters.containsKey('search')
                            ? [8]
                            : [query.page],
                        currentPage: query.page,
                        lastPage: query.filters.isEmpty ? 2 : 1,
                        perPage: 25,
                        total: 2,
                      );
                    },
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(requests.length, 1);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(requests.map((q) => q.page), [1, 2]);
      expect(
        tester
            .widget<ListTile>(find.widgetWithText(ListTile, 'Item 2'))
            .selected,
        isTrue,
      );
      await tester.enterText(find.byType(TextField), 'new');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(requests.last.page, 1);
      expect(requests.last.filters, {'search': 'new'});
      expect(find.text('Item 1'), findsNothing);
      await tester.tap(find.text('Item 8'));
      await tester.pumpAndSettle();
      expect(selected, 8);
      expect(tester.takeException(), isNull);
    },
  );
}
