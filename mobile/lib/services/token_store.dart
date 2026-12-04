import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/session_credentials.dart';

abstract interface class TokenStore {
  Future<SessionCredentials?> read();
  Future<void> write(SessionCredentials credentials);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  static const _key = 'fitmaxxer.sessionCredentials';
  static const _legacyKey = 'fitmaxxer.accessToken';
  final FlutterSecureStorage _storage;
  @override
  Future<SessionCredentials?> read() async {
    final value = await _storage.read(key: _key);
    // Old installations have no refresh credential and must sign in once.
    await _storage.delete(key: _legacyKey);
    if (value == null) return null;
    try {
      return SessionCredentials.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
    } on FormatException {
      await clear();
      return null;
    } on TypeError {
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(SessionCredentials credentials) async {
    // Replace the entire pair in one secure-storage operation.
    await _storage.write(key: _key, value: jsonEncode(credentials.toJson()));
    await _storage.delete(key: _legacyKey);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _key);
    await _storage.delete(key: _legacyKey);
  }
}
