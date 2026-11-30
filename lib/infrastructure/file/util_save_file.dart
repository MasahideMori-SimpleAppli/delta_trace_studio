import 'package:delta_trace_studio/infrastructure/file/util_save_file/util_save_file_io.dart'
    if (dart.library.js) 'package:delta_trace_studio/infrastructure/file/util_save_file/util_save_file_web.dart';
import 'package:intl/intl.dart';

class UtilSaveFile {
  /// (en) Saves data to a file chosen by the user on desktop,
  /// or downloads it on the web.
  ///
  /// (ja) デスクトップではユーザーが選んだファイルにデータを保存し、
  /// Web ではダウンロードします。
  ///
  /// * [data] : The data to save.
  /// * [fileName] : The suggested file name.
  /// * [typeLabel] : The label of the file type shown in the save dialog.
  /// * [extension] : The file extension without a dot.
  ///
  /// Returns false if the user cancelled.
  static Future<bool> save(
    List<int> data,
    String fileName,
    String typeLabel,
    String extension,
  ) {
    return UtilSaveFileImpl.save(data, fileName, typeLabel, extension);
  }

  /// (en) Returns a timestamp for file names, such as 20261201T120000.
  ///
  /// (ja) ファイル名用のタイムスタンプ（例：20261201T120000）を返します。
  ///
  /// * [now] : The time.
  static String timestamp(DateTime now) =>
      DateFormat("yyyyMMdd'T'HHmmss").format(now);
}
