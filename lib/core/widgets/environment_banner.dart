import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../constants/app_colors.dart';

/// Кольорова смуга вгорі екрана, яка позначає не робоче середовище (dev).
///
/// Смуга не перехоплює натискання й не змінює розташування екранів.
/// Показується лише коли `AppConfig.showEnvironmentBadge` дорівнює `true`.
class EnvironmentBanner extends StatelessWidget {
  const EnvironmentBanner({
    super.key,
    required this.config,
    required this.child,
  });

  /// Ключ смуги: за ним тест перевіряє, чи вона показана.
  static const Key stripKey = ValueKey<String>('environment_strip');

  final AppConfig config;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!config.showEnvironmentBadge) return child;
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        child,
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: SizedBox(
              key: stripKey,
              height: 4,
              child: ColoredBox(color: AppColors.amber),
            ),
          ),
        ),
      ],
    );
  }
}
