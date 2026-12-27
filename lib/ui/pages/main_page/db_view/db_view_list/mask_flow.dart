import 'dart:convert';

import 'package:delta_trace_db/delta_trace_db.dart';
// ignore: implementation_imports
import 'package:delta_trace_db/src/db/util_non_finite.dart';
import 'package:delta_trace_studio/main.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:delta_trace_studio/ui/pages/main_page/db_view/db_view_list/collection_actions.dart';
import 'package:delta_trace_studio/ui/pages/main_page/query/query_with_time.dart';
import 'package:flutter/material.dart';

/// (en) The settings chosen in the mask dialog.
///
/// (ja) マスクのダイアログで選ばれた設定です。
typedef MaskChoice = ({List<String> fields, dynamic value, bool addMissing});

/// (en) Lets the user choose keys and a value, and overwrites those keys of
/// all items in the selected collection with the value.
/// The query is recorded in the applied query history.
///
/// (ja) ユーザーが選んだキーの値を、選択中のコレクションの全要素で
/// 指定の値に上書きします。
/// 実行したクエリは適用済みクエリの履歴に記録します。
///
/// * [context] : The context used to show dialogs and messages.
/// * [target] : The selected collection name.
///
/// Returns true if the mask was applied.
Future<bool> maskFlow(BuildContext context, String target) async {
  final l10n = AppLocalizations.of(context)!;
  final keysResult = localDB.executeQuery(
    RawQueryBuilder.getKeys(target: target).build(),
  );
  if (!keysResult.isSuccess) {
    showOperationFailed(context);
    return false;
  }
  final keys = List<String>.from(keysResult.result.first["keys"])..sort();
  final choice = await showDialog<MaskChoice>(
    context: context,
    builder: (_) => MaskDialog(
      target: target,
      count: localDB.collection(target).length,
      keys: keys,
    ),
  );
  if (choice == null || !context.mounted) return false;
  final now = DateTime.now().toUtc();
  final Query q = RawQueryBuilder.mask(
    target: target,
    maskFields: choice.fields,
    maskValue: choice.value,
    addMissingFields: choice.addMissing,
    cause: uiCause(
      now,
      "Masking keys is performed through user UI actions.",
      "Run mask function.",
    ),
  ).build();
  final r = localDB.executeQuery(q);
  if (!r.isSuccess) {
    showOperationFailed(context);
    return false;
  }
  appliedQueries.add(QueryWithTime(q.toDict(), now));
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(l10n.maskSuccess(r.updateCount)),
      duration: const Duration(seconds: 3),
    ),
  );
  return true;
}

/// (en) The dialog for choosing the keys to mask, the value and the options.
/// It returns a [MaskChoice], or null if cancelled.
///
/// (ja) マスクするキー、値、設定を選ぶダイアログです。
/// [MaskChoice] を返します。キャンセルされた場合は null です。
class MaskDialog extends StatefulWidget {
  /// * [target] : The collection name.
  /// * [count] : The number of items in the collection.
  /// * [keys] : The keys that can be chosen, in display order.
  const MaskDialog({
    super.key,
    required this.target,
    required this.count,
    required this.keys,
  });

  final String target;
  final int count;
  final List<String> keys;

  @override
  State<MaskDialog> createState() => _MaskDialogState();
}

class _MaskDialogState extends State<MaskDialog> {
  final _selected = <String>{};
  String _text = '***';
  bool _isJson = false;
  bool _addMissing = true;

  /// (en) Reads the entered text as the mask value.
  ///
  /// (ja) 入力された文字列をマスク値として読み取ります。
  ///
  /// Returns the value, or null if the text is not valid JSON.
  ({dynamic value})? _readValue() {
    if (!_isJson) return (value: _text);
    try {
      return (value: UtilNonFinite.decode(jsonDecode(_text)));
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final value = _readValue();
    return AlertDialog(
      title: Text(l10n.listMask),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.maskDescription(widget.count, widget.target)),
              const SizedBox(height: 16),
              Text(l10n.maskKeys(_selected.length)),
              const SizedBox(height: 4),
              _buildKeyList(context),
              const SizedBox(height: 16),
              DropdownButtonFormField<bool>(
                initialValue: _isJson,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.maskValueType),
                items: [
                  const DropdownMenuItem(value: false, child: Text('String')),
                  DropdownMenuItem(value: true, child: Text(l10n.maskTypeJson)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _isJson = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: _text,
                decoration: InputDecoration(
                  labelText: l10n.maskValue,
                  errorText: value == null ? l10n.listInvalidJson : null,
                ),
                onChanged: (v) => setState(() => _text = v),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.maskAddMissing),
                subtitle: Text(l10n.maskAddMissingSubtitle),
                value: _addMissing,
                onChanged: (v) => setState(() => _addMissing = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: _selected.isEmpty || value == null
              ? null
              : () => Navigator.pop<MaskChoice>(context, (
                  fields: widget.keys.where(_selected.contains).toList(),
                  value: value.value,
                  addMissing: _addMissing,
                )),
          child: Text(l10n.maskRun),
        ),
      ],
    );
  }

  /// (en) Builds the scrollable list of keys with checkboxes.
  ///
  /// (ja) チェックボックス付きのキーの一覧を作ります。
  ///
  /// * [context] : The build context.
  Widget _buildKeyList(BuildContext context) {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListView.builder(
          itemCount: widget.keys.length,
          itemBuilder: (context, i) {
            final k = widget.keys[i];
            return CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(k),
              value: _selected.contains(k),
              onChanged: (v) => setState(
                () => v == true ? _selected.add(k) : _selected.remove(k),
              ),
            );
          },
        ),
      ),
    );
  }
}
