import 'package:material_ui/material_ui.dart';

import '../providers/theme_provider.dart';

class ThemeScope extends InheritedNotifier<ThemeProvider> {
  const ThemeScope({
    super.key,
    required ThemeProvider controller,
    required super.child,
  }) : super(notifier: controller);
  static ThemeProvider? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeScope>()?.notifier;
}
