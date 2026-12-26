import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:flutter/material.dart';

/// (en) How to import a CSV into an existing collection.
/// If skipKeys is null, the contents are replaced. Otherwise, the rows are
/// added, except those whose values of these keys already exist.
///
/// (ja) 既存のコレクションへの CSV の取り込み方です。
/// skipKeys が null なら内容を置き換えます。それ以外では、これらのキーの値が
/// 既に存在する行を除いて追加します。
typedef CsvImportMode = ({List<String>? skipKeys});

/// (en) The dialog for choosing how to import a CSV into an existing
/// collection. It returns a [CsvImportMode], or null if cancelled.
///
/// (ja) 既存のコレクションへの CSV の取り込み方を選ぶダイアログです。
/// [CsvImportMode] を返します。キャンセルされた場合は null です。
class CsvImportModeDialog extends StatefulWidget {
  /// * [name] : The collection name.
  /// * [rows] : The items converted from the CSV.
  /// * [existing] : The items in the collection.
  const CsvImportModeDialog({
    super.key,
    required this.name,
    required this.rows,
    required this.existing,
  });

  final String name;
  final List<Map<String, dynamic>> rows;
  final List<Map<String, dynamic>> existing;

  @override
  State<CsvImportModeDialog> createState() => _CsvImportModeDialogState();
}

class _CsvImportModeDialogState extends State<CsvImportModeDialog> {
  bool _isAdd = false;
  final _selected = <String>{};
  late final List<String> _keys = widget.rows.isEmpty
      ? []
      : widget.rows.first.keys.toList();

  /// CSV の値は全て文字列なので、これらのキーの値は重複と判定されない。
  late final Set<String> _nonStringKeys = {
    for (final k in _keys)
      if (widget.existing.any((e) => e[k] != null && e[k] is! String)) k,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final int blankCount = _selected.isEmpty
        ? 0
        : widget.rows.where((r) => _selected.every((k) => r[k] == '')).length;
    return AlertDialog(
      title: Text(l10n.csvModeTitle(widget.name)),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: RadioGroup<bool>(
            groupValue: _isAdd,
            onChanged: (v) {
              if (v != null) setState(() => _isAdd = v);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RadioListTile<bool>(
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  title: Text(l10n.csvModeReplace),
                  subtitle: Text(
                    l10n.csvModeReplaceSubtitle(widget.existing.length),
                  ),
                ),
                RadioListTile<bool>(
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  title: Text(l10n.csvModeAdd),
                  subtitle: Text(l10n.csvModeAddSubtitle),
                ),
                if (_isAdd) ...[
                  const SizedBox(height: 16),
                  Text(l10n.csvSkipKeys(_selected.length)),
                  const SizedBox(height: 4),
                  _buildKeyList(context, l10n),
                  const SizedBox(height: 8),
                  Text(l10n.csvSkipKeysDescription),
                  if (blankCount > 0) ...[
                    const SizedBox(height: 8),
                    _buildWarning(context, l10n.csvBlankRows(blankCount)),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: _isAdd && _selected.isEmpty
              ? null
              : () => Navigator.pop<CsvImportMode>(context, (
                  skipKeys: _isAdd
                      ? _keys.where(_selected.contains).toList()
                      : null,
                )),
          child: Text(l10n.csvModeRun),
        ),
      ],
    );
  }

  /// (en) Builds the scrollable list of CSV columns with checkboxes.
  ///
  /// (ja) チェックボックス付きの、CSV の列の一覧を作ります。
  ///
  /// * [context] : The build context.
  /// * [l10n] : The localizations.
  Widget _buildKeyList(BuildContext context, AppLocalizations l10n) {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListView.builder(
          itemCount: _keys.length,
          itemBuilder: (context, i) {
            final k = _keys[i];
            // DB では "." が入れ子の区切りになるため、列名として指定できない。
            final bool hasDot = k.contains('.');
            return CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(k),
              subtitle: hasDot
                  ? Text(l10n.csvKeyHasDot)
                  : _nonStringKeys.contains(k)
                  ? _buildWarning(context, l10n.csvKeyNotString)
                  : null,
              value: _selected.contains(k),
              onChanged: hasDot
                  ? null
                  : (v) => setState(
                      () => v == true ? _selected.add(k) : _selected.remove(k),
                    ),
            );
          },
        ),
      ),
    );
  }

  /// (en) Builds a text with a warning icon.
  ///
  /// (ja) 警告のアイコン付きの文を作ります。
  ///
  /// * [context] : The build context.
  /// * [text] : The text to show.
  Widget _buildWarning(BuildContext context, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.warning_amber,
          size: 18,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(width: 4),
        Expanded(child: Text(text)),
      ],
    );
  }
}
