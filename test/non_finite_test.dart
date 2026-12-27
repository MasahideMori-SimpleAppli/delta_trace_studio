import 'package:delta_trace_db/delta_trace_db.dart';
import 'package:delta_trace_studio/main.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_tree.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget view) async {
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
          {"id": 1, "v": double.nan},
          {
            "id": 2,
            "v": [double.negativeInfinity],
          },
        ],
      ).build(),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ja'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: view),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('NaN and Infinity are shown, searched and kept when edited', (
    tester,
  ) async {
    await pump(tester, const DbViewList());
    expect(find.textContaining(r'"$float": "NaN"'), findsOneWidget);
    expect(find.textContaining(r'"$float": "-Infinity"'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '-infinity');
    await tester.pumpAndSettle();
    expect(find.textContaining(r'"$float": "NaN"'), findsNothing);
    expect(find.textContaining(r'"$float": "-Infinity"'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(ElevatedButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(localDB.collection("users").raw[1], {
      "id": 2,
      "v": [double.negativeInfinity],
    });
  });

  testWidgets('NaN and Infinity are shown in the tree', (tester) async {
    await pump(tester, const DbViewTree());
    expect(find.textContaining(r'{"$float":"NaN"}'), findsOneWidget);
  });
}
