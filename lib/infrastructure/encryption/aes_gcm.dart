import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:delta_trace_studio/infrastructure/encryption/web_crypto_support/web_crypto_support_io.dart'
    if (dart.library.js_interop) 'package:delta_trace_studio/infrastructure/encryption/web_crypto_support/web_crypto_support_web.dart';
import 'package:pointycastle/export.dart';
import 'package:webcrypto/webcrypto.dart' show AesGcmSecretKey;

/// (en) Encrypts and decrypts with AES-GCM. webcrypto is used if possible, and
/// pointycastle, which is slow, is used otherwise. The format is the same.
///
/// (ja) AES-GCM で暗号化と復号をします。可能なら webcrypto を使い、使えない場合は
/// 低速な pointycastle を使います。どちらも形式は同じです。
class AesGcm {
  static const int _nonceLength = 12;
  static const int _tagLength = 16;

  /// (en) Whether webcrypto can be used in this environment.
  ///
  /// (ja) この環境で webcrypto を使えるかどうか。
  static bool get isFastSupported => isWebCryptoSupported;

  /// (en) Whether the length of the key is supported by webcrypto.
  /// It does not support 192 bit keys.
  ///
  /// (ja) 鍵の長さに webcrypto が対応しているかどうか。192ビットの鍵には対応していません。
  ///
  /// * [keyHex] : AES key in hexadecimal.
  static bool isFastKeyLength(String keyHex) => keyHex.length != 48;

  /// (en) It is encrypted using AES-GCM. The nonce(12 bytes) is added to the beginning of the bytecode.
  /// AAD is not currently supported.
  ///
  /// (ja) AES-GCMで暗号化します。nonce(12 bytes)はバイトコード先頭に付与する方式です。
  /// 現在、AADには対応していません。
  ///
  /// * [data] : Data obtained by converting DeltaTraceDatabase to Dict.
  /// * [keyHex]: AES key (32 bytes will be AES-256)
  Future<Uint8List> encryptJson(
    Map<String, dynamic> data,
    String keyHex,
  ) async {
    final rnd = Random.secure();
    final nonce = Uint8List.fromList(
      List.generate(_nonceLength, (_) => rnd.nextInt(256)),
    );
    final jsonBytes = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(data),
    );
    final cipherText = await _process(true, jsonBytes, nonce, keyHex);
    return (BytesBuilder(copy: false)
          ..add(nonce)
          ..add(cipherText))
        .takeBytes();
  }

  /// (en) Decrypt using AES GCM. The nonce (12 bytes) is read as the method given at the beginning of the bytecode.
  /// AAD is not currently supported.
  ///
  /// (ja) AES GCMで復号化します。nonce(12 bytes)はバイトコード先頭に付与されている方式として読み込みます。
  /// 現在、AADには対応していません。
  ///
  /// * [data] : The encrypted bytes, which must be formatted with a leading nonce.
  /// * [keyHex] : AES key (32 bytes will be AES-256)
  Future<Map<String, dynamic>> decryptJson(
    Uint8List data,
    String keyHex,
  ) async {
    if (data.length < _nonceLength + _tagLength) {
      throw Exception("Data too short: not in nonce + ciphertext+tag format.");
    }
    final decrypted = await _process(
      false,
      data.sublist(_nonceLength),
      data.sublist(0, _nonceLength),
      keyHex,
    );
    return json.decode(utf8.decode(decrypted)) as Map<String, dynamic>;
  }

  /// (en) Encrypts or decrypts the data.
  ///
  /// (ja) データを暗号化、または復号します。
  ///
  /// * [encrypt] : True to encrypt, false to decrypt.
  /// * [data] : The plain data, or the ciphertext followed by the tag.
  /// * [nonce] : The nonce (12 bytes).
  /// * [keyHex] : AES key in hexadecimal.
  Future<Uint8List> _process(
    bool encrypt,
    Uint8List data,
    Uint8List nonce,
    String keyHex,
  ) async {
    final key = Uint8List.fromList(
      List<int>.generate(
        keyHex.length ~/ 2,
        (i) => int.parse(keyHex.substring(i * 2, i * 2 + 2), radix: 16),
      ),
    );
    if (isFastSupported && isFastKeyLength(keyHex)) {
      final secretKey = await AesGcmSecretKey.importRawKey(key);
      return encrypt
          ? await secretKey.encryptBytes(data, nonce)
          : await secretKey.decryptBytes(data, nonce);
    }
    final gcm = GCMBlockCipher(AESEngine())
      ..init(
        encrypt,
        AEADParameters(
          KeyParameter(key),
          _tagLength * 8,
          nonce,
          Uint8List(0), // AAD (None と同等)
        ),
      );
    return gcm.process(data);
  }
}
