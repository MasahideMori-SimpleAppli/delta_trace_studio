import 'package:delta_trace_db/delta_trace_db.dart';
import 'package:delta_trace_studio/main.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:delta_trace_studio/ui/pages/main_page/csv_import_flow.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const existing = [
    {"name": "佐藤", "email": "a@example.com", "price": 100, "x.y": "1"},
  ];

  /// CSV を「users」に取り込む操作を、取り込み方のダイアログまで進める。
  Future<void> start(WidgetTester tester, String csv) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    localDB = DeltaTraceDatabase();
    appliedQueries.clear();
    localDB.executeQuery(
      RawQueryBuilder.add(target: "users", rawAddData: existing).build(),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ja'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  importCsvText(context, csv, UtilCsv.toItems(csv), "users"),
              child: const Text('start'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('決定'));
    await tester.pumpAndSettle();
    expect(find.text('「users」は既に存在します'), findsOneWidget);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  const csv =
      'name,email,price,x.y\n'
      '佐藤,a@example.com,100,1\n'
      '鈴木,,200,2\n'
      '田中,,300,3\n';

  testWidgets('replace all', (tester) async {
    await start(tester, csv);
    await tap(tester, '取り込む');
    expect(localDB.collection("users").raw, UtilCsv.toItems(csv));
    expect(appliedQueries.length, 1);
  });

  testWidgets('add without duplicates', (tester) async {
    await start(tester, csv);
    await tap(tester, '重複を除いて追加する');
    final run = find.widgetWithText(ElevatedButton, '取り込む');
    expect(tester.widget<ElevatedButton>(run).onPressed, null);
    // 数値のある price だけに印が付き、「.」を含むキーは選べない。
    expect(find.textContaining('文字列以外の値'), findsOneWidget);
    await tap(tester, 'x.y');
    expect(tester.widget<ElevatedButton>(run).onPressed, null);
    // 空欄の注意は、選んだキーが全て空欄の行がある場合だけ出る。
    await tap(tester, 'email');
    expect(find.textContaining('空欄の行が 2 件'), findsOneWidget);
    await tap(tester, 'name');
    expect(find.textContaining('空欄の行が'), findsNothing);
    await tap(tester, '取り込む');
    expect(localDB.collection("users").raw, [
      ...existing,
      ...UtilCsv.toItems(csv).skip(1),
    ]);
    expect(find.text('3 件中 2 件を「users」に追加しました（重複 1 件）。'), findsOneWidget);
    expect(appliedQueries.length, 1);
  });

  testWidgets('all rows are duplicates, and cancel', (tester) async {
    await start(tester, 'name\n佐藤\n佐藤');
    await tap(tester, '重複を除いて追加する');
    await tap(tester, 'name');
    await tap(tester, '取り込む');
    expect(localDB.collection("users").raw, existing);
    expect(find.text('追加する行はありませんでした（重複 2 件）。'), findsOneWidget);

    await start(tester, csv);
    await tap(tester, 'キャンセル');
    expect(localDB.collection("users").raw, existing);
    expect(appliedQueries, isEmpty);
  });
}
