import 'package:delta_trace_studio/infrastructure/encryption/aes_gcm.dart';
import 'package:delta_trace_studio/main.dart';
import 'package:delta_trace_studio/src/generated/i18n/app_localizations.dart';
import 'package:delta_trace_studio/ui/pages/main_page/main_page_dialogs.dart';
import 'package:flutter/material.dart';

/// (en) Asks the user for an AES-GCM key in hexadecimal. If the process will be
/// slow with the key, it also asks whether to continue.
///
/// (ja) AES-GCM の鍵を16進数でユーザーに入力してもらいます。
/// その鍵では処理が遅くなる場合は、続けるかどうかも確認します。
///
/// * [context] : The context used to show the dialogs.
/// * [exportOptions] : Specify this when encrypting. The user also selects the
/// length of the key, and it is changed directly by the dialog.
///
/// Returns the entered key (32 / 48 / 64 characters), or null if cancelled.
Future<String?> askAesGcmKey(
  BuildContext context, {
  ExportOptions? exportOptions,
}) async {
  final String? key = await _showHEXKeyInputDialog(context, exportOptions);
  if (key == null || !context.mounted) return null;
  final bool isFastKey = AesGcm.isFastKeyLength(key);
  if (AesGcm.isFastSupported && isFastKey) return key;
  if (!await _showSlowEncryptionDialog(context, isFastKey)) return null;
  // 処理中は画面が止まるので、ダイアログが閉じ終わるのを待つ
  await Future<void>.delayed(const Duration(milliseconds: 300));
  return key;
}

/// (en) Asks the user for an AES-GCM key in hexadecimal.
/// The input is kept in aesGcmKeyController.
///
/// (ja) AES-GCM の鍵を16進数でユーザーに入力してもらいます。
/// 入力内容は aesGcmKeyController に保持されます。
///
/// * [context] : The context used to show the dialog.
/// * [exportOptions] : If not null, the user also selects the length of the key.
///
/// Returns the entered key, or null if cancelled.
Future<String?> _showHEXKeyInputDialog(
  BuildContext context,
  ExportOptions? exportOptions,
) {
  final l10n = AppLocalizations.of(context)!;
  bool obscure = true;
  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      String? keyError;
      return StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final int? bits = exportOptions?.aesKeyBits;
          return AlertDialog(
            title: Text(l10n.dialog_aesGcmTitle),
            content: SizedBox(
              width: 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (exportOptions != null) ...[
                    DropdownButtonFormField<int>(
                      initialValue: bits,
                      decoration: InputDecoration(labelText: l10n.aesKeySize),
                      items: [
                        DropdownMenuItem(
                          value: 256,
                          child: Text(l10n.aesKeySize256),
                        ),
                        DropdownMenuItem(
                          value: 192,
                          child: Text(l10n.aesKeySize192),
                        ),
                        DropdownMenuItem(
                          value: 128,
                          child: Text(l10n.aesKeySize128),
                        ),
                      ],
                      onChanged: (v) => setDialogState(() {
                        exportOptions.aesKeyBits = v!;
                        keyError = null;
                      }),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextField(
                    controller: aesGcmKeyController,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: bits == null
                          ? "Hex key: 32 / 48 / 64 chars (= 16 / 24 / 32 bytes)"
                          : "Hex key: ${bits ~/ 4} chars (= ${bits ~/ 8} bytes)",
                      errorText: keyError,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure ? Icons.visibility_off : Icons.visibility,
                        ),
                        onPressed: () =>
                            setDialogState(() => obscure = !obscure),
                      ),
                    ),
                    onChanged: (_) {
                      if (keyError != null) {
                        setDialogState(() => keyError = null);
                      }
                    },
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, null),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () {
                  final key = aesGcmKeyController.text.trim();
                  final bool isValid = bits == null
                      ? const [32, 48, 64].contains(key.length)
                      : key.length == bits ~/ 4;
                  if (!isValid) {
                    setDialogState(
                      () => keyError = bits == null
                          ? l10n.aesKeyLengthError
                          : l10n.aesKeyLengthErrorSelected(bits ~/ 4),
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, key);
                },
                child: Text(l10n.ok),
              ),
            ],
          );
        },
      );
    },
  );
}

/// (en) Tells the user that the process will be slow, and asks whether to
/// continue.
///
/// (ja) 処理が遅くなることをユーザーに知らせ、続けるかどうかを確認します。
///
/// * [context] : The context used to show the dialog.
/// * [isFastKey] : False if the reason is the length of the key, true if the
/// reason is the environment.
///
/// Returns true if the user chose to continue.
Future<bool> _showSlowEncryptionDialog(
  BuildContext context,
  bool isFastKey,
) async {
  final l10n = AppLocalizations.of(context)!;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(l10n.slowEncryptionTitle),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Text(
            "${isFastKey ? l10n.slowEncryptionPage : l10n.slowEncryptionKey}\n"
            "${l10n.slowEncryptionTime}",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.continueLabel),
          ),
        ],
      );
    },
  );
  return ok ?? false;
}
