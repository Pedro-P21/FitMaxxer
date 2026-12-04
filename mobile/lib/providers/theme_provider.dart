import 'package:material_ui/material_ui.dart';

import '../services/theme_preference_store.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider({ThemePreferenceStore? store})
    : _store = store ?? DeviceThemePreferenceStore();
  final ThemePreferenceStore _store;
  bool dark = false;
  bool saving = false;
  String? error;
  int _revision = 0;
  bool _disposed = false;
  ThemeMode get mode => dark ? ThemeMode.dark : ThemeMode.light;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> restore() async {
    final revision = _revision;
    try {
      final saved = await _store.readDarkMode();
      if (_disposed || revision != _revision) return;
      dark = saved;
      notifyListeners();
    } catch (_) {
      // Appearance storage must not prevent the app from opening.
    }
  }

  Future<void> setDark(bool enabled) async {
    if (saving || enabled == dark || _disposed) return;
    ++_revision;
    final previous = dark;
    dark = enabled;
    saving = true;
    error = null;
    notifyListeners();
    try {
      await _store.writeDarkMode(enabled);
    } catch (_) {
      dark = previous;
      error = 'Could not save your appearance. Please try again.';
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
