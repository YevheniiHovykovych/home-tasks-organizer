import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimens.dart';
import '../theme/app_text_styles.dart';
import 'secondary_button.dart';

/// Повідомлення замість вмісту екрана: порожній список, помилка
/// завантаження, відсутні дані. За потреби має кнопку дії.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;

    return Center(
      child: Padding(
        padding: AppSpacing.screen,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.m,
          children: [
            Icon(icon, size: 56, color: AppColors.textSecondary),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            if (label != null)
              SecondaryButton(label: label, onPressed: onAction),
          ],
        ),
      ),
    );
  }
}
