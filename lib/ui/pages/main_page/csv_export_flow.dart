import 'dart:convert';

import 'package:delta_trace_db/delta_trace_db.dart';
import 'package:delta_trace_studio/infrastructure/file/util_save_file.dart';
import 'package:delta_trace_studio/main.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:flutter/material.dart';

/// (en) The options for exporting a collection to CSV. The export dialog
/// changes these values directly, so the choices are kept even if it is
/// cancelled.
///
/// (ja) コレクションの CSV 書き出しの設定です。書き出しダイアログがこの値を
/// 直接変更するため、キャンセルしても選択内容は保持されます。
class CsvExportOptions {
  /// (en) The name of the collection to export, or null if not chosen yet.
  ///
  /// (ja) 書き出すコレクションの名前。まだ選ばれていなければ null。
  String? target;

  /// (en) Whether to add a BOM at the beginning of the file.
  ///
  /// (ja) ファイルの先頭に BOM を付けるかどうか。
  bool addBom = false;

  /// (en) Whether to replace line breaks in string values with spaces.
  ///
  /// (ja) 文字列の値の中の改行を空白に置き換えるかどうか。
  bool replaceLineBreaks = false;
}

/// (en) Lets the user choose a collection and the options, and saves all
/// items of the collection as a UTF-8 CSV file made with UtilCsv.fromItems
/// of DeltaTraceDB. The file name is (collection name)_(local timestamp).csv.
/// Does nothing if the database has no collections.
///
/// (ja) ユーザーにコレクションと設定を選んでもらい、そのコレクションの全要素を
/// DeltaTraceDB の UtilCsv.fromItems で作った UTF-8 の CSV ファイルとして
/// 保存します。ファイル名は (コレクション名)_(ローカル時刻のタイムスタンプ).csv です。
/// データベースにコレクションが無い場合は何もしません。
///
/// * [context] : The context used to show dialogs and messages.
/// * [options] : The options, changed directly by the dialog.
Future<void> exportCsvFlow(
  BuildContext context,
  CsvExportOptions options,
) async {
  final l10n = AppLocalizations.of(context)!;
  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  final collections = localDB.raw.keys.toList();
  if (collections.isEmpty) return;
  if (!collections.contains(options.target)) options.target = collections.first;
  if (!await _showCsvExportDialog(context, collections, options)) return;
  final target = options.target!;
  final items = localDB.collection(target).raw;
  final String csv;
  try {
    csv = UtilCsv.fromItems(
      options.replaceLineBreaks
          ? items.map(_replaceLineBreaks).toList()
          : items,
    );
  } on ArgumentError {
    if (context.mounted) showMessage(l10n.csvExportValueError);
    return;
  }
  final fileName =
      "${target.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')}_"
      "${UtilSaveFile.timestamp(DateTime.now())}.csv";
  try {
    final saved = await UtilSaveFile.save(
      utf8.encode(options.addBom ? '﻿$csv' : csv),
      fileName,
      'CSV',
      'csv',
    );
    if (saved && context.mounted) showMessage(l10n.csvExportSuccess);
  } catch (e) {
    if (context.mounted) showMessage('Error: $e');
  }
}

/// (en) Returns a copy of an item whose top-level string values have
/// each line break (CRLF, CR or LF) replaced with a space.
/// Line breaks in nested values are escaped in JSON, so they are not changed.
///
/// (ja) 第1階層の文字列の値の改行（CRLF、CR、LF）をそれぞれ空白1つに置き換えた
/// 要素のコピーを返します。入れ子の値の改行は JSON でエスケープされるため変更しません。
///
/// * [item] : The item.
Map<String, dynamic> _replaceLineBreaks(Map<String, dynamic> item) => {
  for (final e in item.entries)
    e.key: e.value is String
        ? (e.value as String).replaceAll(RegExp(r'\r\n|\r|\n'), ' ')
        : e.value,
};

/// (en) Asks the user for the collection to export and the CSV export options.
///
/// (ja) 書き出すコレクションと CSV 書き出しの設定をユーザーに選んでもらいます。
///
/// * [context] : The context used to show the dialog.
/// * [collections] : The collection names.
/// * [options] : The options, changed directly by the dialog.
/// Its target must be one of [collections].
///
/// Returns true if the user chose OK.
Future<bool> _showCsvExportDialog(
  BuildContext context,
  List<String> collections,
  CsvExportOptions options,
) async {
  final l10n = AppLocalizations.of(context)!;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final target = options.target!;
          final count = localDB.collection(target).length;
          return AlertDialog(
            title: Text(l10n.csvExportTitle),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600, minWidth: 320),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: target,
                    decoration: InputDecoration(
                      labelText: l10n.csvExportTarget,
                    ),
                    items: collections
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(c),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => options.target = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.csvExportDescription(count, target)),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: Text(l10n.csvExportAddBom),
                    subtitle: Text(l10n.csvExportAddBomSubtitle),
                    value: options.addBom,
                    onChanged: (v) => setDialogState(() => options.addBom = v),
                  ),
                  SwitchListTile(
                    title: Text(l10n.csvExportReplaceLineBreaks),
                    subtitle: Text(l10n.csvExportReplaceLineBreaksSubtitle),
                    value: options.replaceLineBreaks,
                    onChanged: (v) =>
                        setDialogState(() => options.replaceLineBreaks = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(l10n.cancel),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(l10n.ok),
              ),
            ],
          );
        },
      );
    },
  );
  return ok ?? false;
}
