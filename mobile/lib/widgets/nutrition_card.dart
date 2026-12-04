import 'package:material_ui/material_ui.dart';

import '../models/nutrition.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class NutritionCard extends StatelessWidget {
  const NutritionCard({
    super.key,
    required this.nutrients,
    this.label = 'NUTRITION FOR THIS PORTION',
    this.precise = false,
  });
  final Nutrients? nutrients;
  final String label;
  final bool precise;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.of(context).surface,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.textStyle(
            context,
            10,
            weight: FontWeight.w500,
            color: AppColors.of(context).muted,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '${nutrients?.calories.round() ?? '—'} kcal',
          style: AppTheme.textStyle(
            context,
            36,
            weight: FontWeight.w700,
            color: AppColors.of(context).blue,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e in {
              'Protein': nutrients?.protein,
              'Carbs': nutrients?.carbs,
              'Fat': nutrients?.fat,
            }.entries)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${e.value == null
                          ? '—'
                          : precise
                          ? amountText(e.value!)
                          : e.value!.round()} g',
                      style: AppTheme.textStyle(
                        context,
                        18,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      e.key,
                      style: AppTheme.textStyle(
                        context,
                        11,
                        color: AppColors.of(context).muted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class InlineNotice extends StatelessWidget {
  const InlineNotice(
    this.message, {
    super.key,
    this.error = false,
    this.success = false,
    this.warning = false,
  });
  final String message;
  final bool error, success, warning;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: error
            ? AppColors.of(context).pale
            : warning
            ? AppColors.of(context).warningBackground
            : success
            ? AppColors.of(context).successBackground
            : AppColors.of(context).pale,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          if (!error) ...[
            Icon(
              warning ? Icons.warning_amber_rounded : Icons.check,
              size: 16,
              color: warning
                  ? AppColors.of(context).warning
                  : success
                  ? AppColors.of(context).success
                  : AppColors.of(context).blue,
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              message,
              style: AppTheme.textStyle(
                context,
                13,
                weight: FontWeight.w500,
                color: error
                    ? AppColors.of(context).destructive
                    : warning
                    ? AppColors.of(context).warning
                    : success
                    ? AppColors.of(context).success
                    : AppColors.of(context).blue,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
