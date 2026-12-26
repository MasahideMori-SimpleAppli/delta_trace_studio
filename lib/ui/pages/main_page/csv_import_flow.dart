import 'dart:convert';

import 'package:delta_trace_db/delta_trace_db.dart';
import 'package:delta_trace_studio/main.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:delta_trace_studio/ui/pages/main_page/csv_import_mode_dialog.dart';
import 'package:delta_trace_studio/ui/pages/main_page/query/query_with_time.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

/// (en) Lets the user pick a CSV file and adds it to the current database
/// as a collection with the addCsv query of DeltaTraceDB. Each row becomes
/// an item of {header: cell text}. The CSV is checked with UtilCsv first,
/// so that errors can be shown in the user's language.
/// If the collection already exists, the user chooses whether to replace its
/// contents with the clearAddCsv query, or to add the rows without duplicates.
/// The query, which contains the CSV text, is recorded in the applied query
/// history.
///
/// (ja) ユーザーが選んだ CSV ファイルを、現在のデータベースにコレクションとして
/// DeltaTraceDB の addCsv クエリで追加します。各行は {ヘッダー: セルの文字列} の
/// 要素になります。エラーを利用者の言語で表示できるように、先に UtilCsv で
/// CSV を検査します。
/// 同名のコレクションがある場合は、clearAddCsv クエリで内容を置き換えるか、
/// 重複を除いて追加するかをユーザーが選びます。
/// 実行したクエリ（CSV の文字列を含む）は、適用済みクエリの履歴に記録します。
///
/// * [context] : The context used to show dialogs and messages.
///
/// Returns the name of the imported collection, or null if nothing was imported.
Future<String?> importCsvFlow(BuildContext context) async {
  final l10n = AppLocalizations.of(context)!;
  void showMessage(String text) => _showMessage(context, text);

  const XTypeGroup typeGroup = XTypeGroup(label: 'CSV', extensions: ['csv']);
  final XFile? file = await openFile(acceptedTypeGroups: [typeGroup]);
  if (file == null || !context.mounted) return null;
  final String text;
  final List<Map<String, dynamic>> items;
  try {
    try {
      text = utf8.decode(await file.readAsBytes());
    } on FormatException {
      if (context.mounted) showMessage(l10n.csvEncodingError);
      return null;
    }
    items = UtilCsv.toItems(text);
  } on CsvFormatError catch (e) {
    if (context.mounted) showMessage(_csvErrorText(l10n, e));
    return null;
  } catch (e) {
    if (context.mounted) showMessage('Error: $e');
    return null;
  }
  if (!context.mounted) return null;
  final defaultName = file.name.replaceFirst(
    RegExp(r'\.csv$', caseSensitive: false),
    '',
  );
  return importCsvText(context, text, items, defaultName);
}

/// (en) Asks for the target collection and imports the CSV text into it.
///
/// (ja) 取り込み先のコレクションを尋ね、CSV の文字列を取り込みます。
///
/// * [context] : The context used to show dialogs and messages.
/// * [text] : The CSV text.
/// * [items] : The items converted from the text.
/// * [defaultName] : The initial collection name.
///
/// Returns the name of the target collection, or null if cancelled or failed.
Future<String?> importCsvText(
  BuildContext context,
  String text,
  List<Map<String, dynamic>> items,
  String defaultName,
) async {
  final l10n = AppLocalizations.of(context)!;
  final String? name = await _showCollectionNameDialog(
    context,
    l10n,
    defaultName,
  );
  if (name == null || !context.mounted) return null;
  final existing = localDB.findCollection(name);
  CsvImportMode? mode;
  if (existing != null) {
    mode = await showDialog<CsvImportMode>(
      context: context,
      builder: (_) =>
          CsvImportModeDialog(name: name, rows: items, existing: existing.raw),
    );
    if (mode == null || !context.mounted) return null;
  }
  final List<String>? skipKeys = mode?.skipKeys;

  final now = DateTime.now().toUtc();
  final cause = Cause(
    who: Actor(EnumActorType.system, "DeltaTraceStudio"),
    when: TemporalTrace(
      nodes: [TimestampNode(timestamp: now, location: "DeltaTraceStudio App")],
    ),
    what: "Importing a CSV file is performed through user UI actions.",
    why: "Run CSV import function.",
    from: "DeltaTraceStudio App",
  );
  final Query q = existing != null && skipKeys == null
      ? QueryBuilder.clearAddCsv(
          target: name,
          csvText: text,
          cause: cause,
        ).build()
      : QueryBuilder.addCsv(
          target: name,
          csvText: text,
          skipDuplicateKeys: skipKeys,
          // 全ての行が重複していても、失敗として扱わない。
          mustAffectAtLeastOne: skipKeys == null,
          cause: cause,
        ).build();
  final r = localDB.executeQuery(q);
  if (!r.isSuccess) {
    _showMessage(context, l10n.listOperationFailed);
    return null;
  }
  appliedQueries.add(QueryWithTime(q.toDict(), now));
  final int added = r.updateCount;
  final int skipped = items.length - added;
  _showMessage(
    context,
    skipKeys == null
        ? l10n.csvImportSuccess(items.length, name)
        : added == 0
        ? l10n.csvAddNothing(skipped)
        : l10n.csvAddSuccess(items.length, added, name, skipped),
  );
  return name;
}

/// (en) Shows a message at the bottom of the screen.
///
/// (ja) 画面の下部にメッセージを表示します。
///
/// * [context] : The context used to show the message.
/// * [text] : The message.
void _showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text), duration: const Duration(seconds: 3)),
  );
}

/// (en) Returns the message for a CSV error.
///
/// (ja) CSV のエラーに対応するメッセージを返します。
///
/// * [l10n] : The localizations.
/// * [e] : The CSV error.
String _csvErrorText(AppLocalizations l10n, CsvFormatError e) {
  switch (e.kind) {
    case EnumCsvErrorKind.header:
      return l10n.csvHeaderError;
    case EnumCsvErrorKind.columnCount:
      return l10n.csvColumnCountError(e.line);
    case EnumCsvErrorKind.format:
      return l10n.csvFormatError(e.line);
  }
}

/// (en) Asks the user for the target collection name.
///
/// (ja) 取り込み先のコレクション名をユーザーに入力してもらいます。
///
/// * [context] : The context used to show the dialog.
/// * [l10n] : The localizations.
/// * [initial] : The initial name.
///
/// Returns the entered name, or null if cancelled.
Future<String?> _showCollectionNameDialog(
  BuildContext context,
  AppLocalizations l10n,
  String initial,
) {
  String name = initial;
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: Text(l10n.csvCollectionNameTitle),
        content: TextFormField(
          initialValue: initial,
          autofocus: true,
          onChanged: (v) => setState(() => name = v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: name.isEmpty
                ? null
                : () => Navigator.pop(dialogContext, name),
            child: Text(l10n.ok),
          ),
        ],
      ),
    ),
  );
}
