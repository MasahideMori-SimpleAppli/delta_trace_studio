import 'dart:io';

import 'package:file_selector/file_selector.dart';

class UtilSaveFileImpl {
  /// (en) Saves data to a file chosen by the user (for desktop etc.).
  ///
  /// (ja) ユーザーが選んだファイルにデータを保存します（デスクトップ等向け）。
  ///
  /// * [data] : The data to save.
  /// * [fileName] : The suggested file name.
  /// * [typeLabel] : The label of the file type shown in the dialog.
  /// * [extension] : The file extension without a dot.
  ///
  /// Returns false if the user cancelled.
  static Future<bool> save(
    List<int> data,
    String fileName,
    String typeLabel,
    String extension,
  ) async {
    final FileSaveLocation? path = await getSaveLocation(
      suggestedName: fileName,
      acceptedTypeGroups: [
        XTypeGroup(label: typeLabel, extensions: [extension]),
      ],
      confirmButtonText: 'Save',
    );
    if (path == null) return false;
    await File(path.path).writeAsBytes(data);
    return true;
  }
}
