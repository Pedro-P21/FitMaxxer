import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/theme_scope.dart';

class AppearanceSwitch extends StatelessWidget {
  const AppearanceSwitch({super.key});
  @override
  Widget build(BuildContext context) {
    final controller = ThemeScope.maybeOf(context);
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MergeSemantics(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.pale,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.dark_mode_outlined,
                    color: colors.blue,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dark mode',
                        style: AppTheme.textStyle(
                          context,
                          15,
                          weight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'A softer glow after dark',
                        style: AppTheme.textStyle(
                          context,
                          11,
                          color: colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                CupertinoSwitch(
                  key: const ValueKey('dark-mode-switch'),
                  value:
                      controller?.dark ??
                      Theme.of(context).brightness == Brightness.dark,
                  activeTrackColor: AppColors.macroCarbs,
                  inactiveTrackColor: colors.line,
                  thumbColor: AppColors.white,
                  onChanged: controller == null || controller.saving
                      ? null
                      : (value) => unawaited(controller.setDark(value)),
                ),
              ],
            ),
          ),
          if (controller?.error case final error?) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: AppTheme.textStyle(context, 12, color: colors.destructive),
            ),
          ],
        ],
      ),
    );
  }
}
