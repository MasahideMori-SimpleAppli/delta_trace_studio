import 'package:delta_trace_db/delta_trace_db.dart';
import 'package:delta_trace_studio/main.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    localDB = DeltaTraceDatabase();
    appliedQueries.clear();
    selectedTarget = "users";
    localDB.executeQuery(
      RawQueryBuilder.add(
        target: "users",
        rawAddData: [
          {
            "id": 1,
            "address": {"city": "Tokyo"},
          },
          {"id": 2},
        ],
      ).build(),
    );
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ja'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: DbViewList()),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, String label) =>
      tester
          .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, label))
          .onPressed !=
      null;

  testWidgets('copy a collection', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('コレクションを複製'));
    await tester.pumpAndSettle();
    final field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    // 既存の名前と空の名前では実行できない。
    for (final name in ["users", ""]) {
      await tester.enterText(field, name);
      await tester.pump();
      expect(enabled(tester, '決定'), false);
    }
    await tester.enterText(field, "users_copy");
    await tester.pump();
    await tester.tap(find.text('決定'));
    await tester.pumpAndSettle();
    expect(selectedTarget, "users_copy");
    expect(
      localDB.collection("users_copy").raw,
      localDB.collection("users").raw,
    );
    expect(appliedQueries.length, 1);
  });

  testWidgets('mask with JSON null, including hidden items', (tester) async {
    await pump(tester);
    // 検索で2件目だけを表示した状態でも、全件がマスクされる。
    await tester.enterText(find.byType(TextField), '"id":2');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('値をマスク'));
    await tester.pumpAndSettle();
    expect(enabled(tester, 'マスクする'), false);
    await tester.tap(find.text('address.city'));
    await tester.tap(find.text('String'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('JSON（').last);
    await tester.pumpAndSettle();
    // 初期値の *** は JSON ではない。
    expect(enabled(tester, 'マスクする'), false);
    await tester.enterText(find.widgetWithText(TextFormField, 'マスク値'), 'null');
    await tester.pump();
    await tester.tap(find.text('マスクする'));
    await tester.pumpAndSettle();
    expect(localDB.collection("users").raw, [
      {
        "id": 1,
        "address": {"city": null},
      },
      {
        "id": 2,
        "address": {"city": null},
      },
    ]);
    expect(appliedQueries.length, 1);
  });

  testWidgets('mask without adding missing keys', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('値をマスク'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('address.city'));
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.text('マスクする'));
    await tester.pumpAndSettle();
    expect(localDB.collection("users").raw, [
      {
        "id": 1,
        "address": {"city": "***"},
      },
      {"id": 2},
    ]);
    expect(find.text('1 件をマスクしました。'), findsOneWidget);
  });
}
