import 'package:delta_trace_studio/main.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations_en.dart';
import 'package:delta_trace_studio/ui/pages/main_page/aes_key_dialogs.dart';
import 'package:delta_trace_studio/ui/pages/main_page/main_page_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = AppLocalizationsEn();
  String? result;

  /// 鍵の入力を始め、[key] を入力して OK を押す。
  Future<void> enter(
    WidgetTester tester,
    String key, {
    ExportOptions? options,
    String? size,
  }) async {
    result = "not finished";
    aesGcmKeyController.clear();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale("en"),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                result = await askAesGcmKey(context, exportOptions: options),
            child: const Text("start"),
          ),
        ),
      ),
    );
    await tester.tap(find.text("start"));
    await tester.pumpAndSettle();
    if (size != null) {
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(size).last);
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byType(TextField), key);
    await tester.tap(find.text(l10n.ok));
    await tester.pumpAndSettle();
  }

  testWidgets("a fast key does not need a confirmation", (tester) async {
    for (final n in [32, 64]) {
      await enter(tester, "a" * n);
      expect(find.byType(DropdownButtonFormField<int>), findsNothing);
      expect(result, "a" * n);
    }
  });

  testWidgets("a slow key needs a confirmation", (tester) async {
    await enter(tester, "a" * 48);
    expect(find.textContaining(l10n.slowEncryptionKey), findsOneWidget);
    await tester.tap(find.text(l10n.cancel));
    await tester.pumpAndSettle();
    expect(result, isNull);
    await enter(tester, "a" * 48);
    await tester.tap(find.text(l10n.continueLabel));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(result, "a" * 48);
  });

  testWidgets("the key must have the selected length", (tester) async {
    final options = ExportOptions();
    await enter(tester, "a" * 32, options: options);
    expect(find.text(l10n.aesKeyLengthErrorSelected(64)), findsOneWidget);
    await tester.tap(find.text(l10n.cancel));
    await tester.pumpAndSettle();
    await enter(tester, "a" * 32, options: options, size: l10n.aesKeySize128);
    expect(result, "a" * 32);
    expect(options.aesKeyBits, 128);
  });
}
