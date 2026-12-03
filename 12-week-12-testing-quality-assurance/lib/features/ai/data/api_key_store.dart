import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// API key hanya hidup di secure storage (Keystore/Keychain). Tidak pernah
/// ditulis ke log, kode, atau SharedPreferences.
class ApiKeyStore {
  ApiKeyStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _key = 'ai_api_key';

  // ponytail: web tanpa WebCrypto/https bisa gagal baca secure storage,
  // jadi nilai terakhir dicerminkan ke memori (pola sama dengan TokenStore).
  String? _memory;

  Future<String?> read() async {
    try {
      final value = await _storage.read(key: _key);
      if (value != null && value.isNotEmpty) return value;
    } catch (e) {
      debugPrint('api key read gagal: $e');
    }
    return _memory;
  }

  Future<void> write(String value) async {
    _memory = value;
    try {
      await _storage.write(key: _key, value: value);
    } catch (e) {
      debugPrint('api key write gagal: $e');
    }
  }

  Future<void> delete() async {
    _memory = null;
    try {
      await _storage.delete(key: _key);
    } catch (e) {
      debugPrint('api key delete gagal: $e');
    }
  }
}
