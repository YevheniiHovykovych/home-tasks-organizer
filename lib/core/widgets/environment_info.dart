import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../constants/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// Блок «Середовище» на екрані профілю: показує, з якою конфігурацією
/// запущено застосунок (потрібен для перевірки dev/prod під час виконання).
class EnvironmentInfo extends StatelessWidget {
  const EnvironmentInfo({super.key, this.config = AppConfig.current});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        const Text(
          'Середовище виконання (лабораторна №7)',
          style: AppTextStyles.caption,
        ),
        Text(
          'Конфігурація: ${config.environment.label}',
          style: AppTextStyles.body,
        ),
        Text(
          'Логування станів BLoC: '
          '${config.enableLogging ? 'увімкнено' : 'вимкнено'}',
          style: AppTextStyles.body,
        ),
        Text(
          'Позначка середовища: '
          '${config.showEnvironmentBadge ? 'показується' : 'прихована'}',
          style: AppTextStyles.body,
        ),
      ],
    );
  }
}
