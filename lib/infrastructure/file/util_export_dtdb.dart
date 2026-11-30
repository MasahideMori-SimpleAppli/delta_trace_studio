import 'package:delta_trace_studio/infrastructure/file/util_save_file.dart';
import 'package:uuid/uuid.dart';

class UtilExportDTDB {
  /// (en) Saves the database data as a .dtdb file.
  /// The file name is backup_(timestamp)_(8 characters of a UUID).dtdb.
  ///
  /// (ja) データベースのデータを .dtdb ファイルとして保存します。
  /// ファイル名は backup_(タイムスタンプ)_(UUID の8文字).dtdb です。
  ///
  /// * [data] : The dtdb data.
  /// * [isLocalTime] : If false, the timestamp is made from the UTC time.
  /// * [useMicroSec] : If true, the timestamp includes microseconds (6 digits).
  /// Otherwise milliseconds (3 digits).
  ///
  /// Returns false if the user cancelled.
  static Future<bool> exportDTDB(
    List<int> data,
    bool isLocalTime,
    bool useMicroSec,
  ) {
    final DateTime now = isLocalTime ? DateTime.now() : DateTime.now().toUtc();
    final String fraction = useMicroSec
        ? now.microsecond.toString().padLeft(6, '0')
        : now.millisecond.toString().padLeft(3, '0');
    final String uniqueId = const Uuid()
        .v4()
        .replaceAll('-', '')
        .substring(0, 8);
    final String fileName =
        "backup_${UtilSaveFile.timestamp(now)}${fraction}_$uniqueId.dtdb";
    return UtilSaveFile.save(data, fileName, 'Database files', 'dtdb');
  }
}
