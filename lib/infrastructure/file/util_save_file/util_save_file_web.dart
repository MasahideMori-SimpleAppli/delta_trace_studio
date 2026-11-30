import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

@JS("Blob")
extension type Blob._(JSObject _) implements JSObject {
  external factory Blob(JSArray<JSArrayBuffer> blobParts, JSObject? options);

  factory Blob.fromBytes(List<int> bytes) {
    final data = Uint8List.fromList(bytes).buffer.toJS;
    return Blob([data].toJS, null);
  }

  external JSArrayBuffer? get blobParts;

  external JSObject? get options;
}

class UtilSaveFileImpl {
  /// (en) Downloads data as a file (for web).
  ///
  /// (ja) データをファイルとしてダウンロードします（Web 向け）。
  ///
  /// * [data] : The data to save.
  /// * [fileName] : The file name.
  /// * [typeLabel] : Not used on the web.
  /// * [extension] : Not used on the web.
  ///
  /// Always returns true.
  static Future<bool> save(
    List<int> data,
    String fileName,
    String typeLabel,
    String extension,
  ) async {
    final url = web.URL.createObjectURL(Blob.fromBytes(data));
    final JSObject document =
        globalContext.getProperty('document'.toJS) as JSObject;
    final JSObject anchor =
        document.callMethod('createElement'.toJS, 'a'.toJS) as JSObject;
    anchor.setProperty('href'.toJS, url.toJS);
    anchor.setProperty('style'.toJS, 'display: none'.toJS);
    anchor.setProperty('rel'.toJS, 'noopener'.toJS);
    anchor.setProperty('target'.toJS, '_blank'.toJS);
    anchor.setProperty('download'.toJS, fileName.toJS);
    final JSObject? body = document.getProperty('body'.toJS) as JSObject?;
    body?.callMethod('appendChild'.toJS, anchor);
    anchor.callMethod('click'.toJS);
    body?.callMethod('removeChild'.toJS, anchor);
    final JSObject urlObj = globalContext.getProperty('URL'.toJS) as JSObject;
    urlObj.callMethod('revokeObjectURL'.toJS, url.toJS);
    return true;
  }
}
