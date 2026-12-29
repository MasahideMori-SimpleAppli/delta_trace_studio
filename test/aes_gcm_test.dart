import 'dart:convert';
import 'dart:typed_data';

import 'package:delta_trace_db/delta_trace_db.dart';
import 'package:delta_trace_studio/infrastructure/encryption/aes_gcm.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AesGcm AES-GCM Encrypt/Decrypt Tests', () {
    const keyHex =
        "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
    // 32 bytes → AES-256

    final aes = AesGcm();

    test('Encrypt → Decrypt returns original JSON', () async {
      final dtdb = DeltaTraceDatabase();
      dtdb.executeQuery(
        RawQueryBuilder.add(
          target: "test",
          rawAddData: [
            {
              "name": "テスト",
              "value": 123,
              "flag": true,
              "nested": {
                "message": "こんにちは",
                "list": [1, 2, 3],
              },
            },
          ],
        ).build(),
      );
      final original = dtdb.toDict();

      // --- Encrypt ---
      final encrypted = await aes.encryptJson(original, keyHex);
      expect(encrypted.length > 12, true); // nonce + ciphertext + tag

      // --- Decrypt ---
      final decrypted = await aes.decryptJson(encrypted, keyHex);

      expect(decrypted, equals(original));
    });

    test('Different encryptions produce different ciphertext (due to random nonce)', () async {
      final data = {"message": "hello"};

      final enc1 = await aes.encryptJson(data, keyHex);
      final enc2 = await aes.encryptJson(data, keyHex);

      // nonce が毎回ランダム → ciphertext も必ず違う
      expect(enc1, isNot(equals(enc2)));
    });

    test('Invalid data length throws exception', () {
      final tooShort = Uint8List.fromList([1, 2, 3, 4]);

      expect(
        () => aes.decryptJson(tooShort, keyHex),
        throwsA(isA<Exception>()),
      );
    });

    test('Decrypting modified ciphertext throws error', () async {
      final data = {"value": 999};

      final encrypted = await aes.encryptJson(data, keyHex);

      // 暗号文の中身を 1 byte 改ざん（GCM が検出 → エラーになる）
      encrypted[15] ^= 0xFF;

      expect(() => aes.decryptJson(encrypted, keyHex), throwsA(anything));
    });

    // 1.4.5（pointycastle だけ）で暗号化したデータ。192ビットの鍵は今も pointycastle を使う
    const oldFiles = {
      32: "mGAWVOjJJ7LP11l1GysDVVTQYNEoGCEOM+mLw7X5F7ujW3EtKYBsub4YJnoWtQwi9IMxIgUeSyO7g7xrhYU=",
      48: "khJQC3Q74/q8QB7HOXOyRGknyzozXeBQ4kY154y9KDLXNCS6VaLBkoymA9O7OwOUrO+KebSDHnq8wnB775w=",
      64: "4Zb1TkltjYXWG9nP+sOdbFOyZlsix1opxsWL20IbJZQneWRZ7VW/2AvgduzeiKUXdNAgxOF6kHPsfqtstuE=",
    };
    for (final e in oldFiles.entries) {
      test('Files of 1.4.5 can be opened: ${e.key * 4} bit key', () async {
        final key = keyHex.substring(0, e.key);
        const data = {"message": "こんにちは"};
        expect(await aes.decryptJson(base64.decode(e.value), key), data);
        final encrypted = await aes.encryptJson(data, key);
        expect(await aes.decryptJson(encrypted, key), data);
        expect(
          () => aes.decryptJson(encrypted, key.replaceFirst("0", "1")),
          throwsA(anything),
        );
      });
    }
  });
}
