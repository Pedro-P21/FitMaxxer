import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class ThemePreferenceStore {
  Future<bool> readDarkMode();
  Future<void> writeDarkMode(bool dark);
}

/// A separate device preference; signing out does not remove it.
class DeviceThemePreferenceStore implements ThemePreferenceStore {
  DeviceThemePreferenceStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  static const _key = 'fitmaxxer.themeMode';
  final FlutterSecureStorage _storage;
  @override
  Future<bool> readDarkMode() async => await _storage.read(key: _key) == 'dark';
  @override
  Future<void> writeDarkMode(bool dark) =>
      _storage.write(key: _key, value: dark ? 'dark' : 'light');
}
