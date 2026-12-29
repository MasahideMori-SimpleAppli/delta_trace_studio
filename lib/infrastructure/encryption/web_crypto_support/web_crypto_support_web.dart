import 'package:web/web.dart' as web;

/// (en) Whether webcrypto can be used. Browsers provide it only to pages
/// opened with https or localhost.
///
/// (ja) webcrypto を使えるかどうか。ブラウザは、https か localhost で開いた
/// ページでだけ使えるようにしています。
bool get isWebCryptoSupported => web.window.isSecureContext;
