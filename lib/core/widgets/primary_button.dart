import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Основна кнопка підтвердження дії: заливка primary, форма «таблетка».
///
/// Якщо [isLoading] дорівнює `true`, замість підпису показується індикатор
/// завантаження, а кнопка блокується, тож запит не можна надіслати двічі.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.7),
        disabledForegroundColor: Colors.white,
        elevation: 2,
        shadowColor: AppColors.shadow,
        padding: const EdgeInsets.all(14),
        minimumSize: const Size(0, 44),
        shape: const StadiumBorder(),
        textStyle: AppTextStyles.button,
      ),
      child: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label),
    );
  }
}
