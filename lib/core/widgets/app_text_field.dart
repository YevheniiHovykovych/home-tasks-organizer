import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// Текстове поле за макетом: підпис зверху (11 sp), поле заввишки 44 dp
/// із радіусом 8 dp та рамкою 1 dp.
///
/// Віджет не має власного стану. Значенням керує або зовнішній
/// [controller] (екрани з формами), або вбудований [TextFormField] із
/// початковим значенням [initialValue]. Одночасно ці параметри не
/// задають. Якщо поле лежить усередині [Form], то [validator] викликається
/// методом `FormState.validate()`, а текст помилки з'являється під полем.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.validator,
    this.onSubmitted,
    this.onChanged,
    this.enabled = true,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;

  /// Перевірка значення: `null` — коректно, рядок — текст помилки.
  final FormFieldValidator<String>? validator;

  /// Викликається, коли користувач натиснув «Готово» на клавіатурі.
  final VoidCallback? onSubmitted;

  /// Викликається після кожної зміни тексту.
  final ValueChanged<String>? onChanged;

  /// `false` — поле заблоковано (наприклад, під час запиту до сервера).
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final submit = onSubmitted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Text(label, style: AppTextStyles.caption),
        TextFormField(
          controller: controller,
          initialValue: initialValue,
          enabled: enabled,
          obscureText: obscureText,
          autocorrect: !obscureText,
          enableSuggestions: !obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          minLines: maxLines,
          maxLines: maxLines,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: submit == null ? null : (_) => submit(),
          style: AppTextStyles.input,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: AppColors.background,
            hintText: hint,
            hintStyle: AppTextStyles.input.copyWith(
              color: AppColors.textSecondary,
            ),
            errorMaxLines: 2,
            errorStyle: AppTextStyles.caption.copyWith(color: AppColors.error),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 13,
            ),
            border: _border(AppColors.border, 1),
            enabledBorder: _border(AppColors.border, 1),
            focusedBorder: _border(AppColors.primary, 2),
            errorBorder: _border(AppColors.error, 1),
            focusedErrorBorder: _border(AppColors.error, 2),
          ),
        ),
      ],
    );
  }

  static OutlineInputBorder _border(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
