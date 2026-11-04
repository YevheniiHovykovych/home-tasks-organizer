import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Круглий аватар: світла заливка та рамка primary 2 dp.
///
/// Якщо задано [imageUrl], усередині показується фото за HTTPS-посиланням;
/// під час завантаження чи у разі помилки — піктограма користувача.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.size, this.child, this.imageUrl});

  final double size;

  /// Вміст аватара (ініціали), за макетом — порожній.
  final Widget? child;

  /// Посилання на фото профілю.
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: _content(),
    );
  }

  Widget? _content() {
    final url = imageUrl;
    if (url == null || url.isEmpty) return child;

    final placeholder = Icon(
      Icons.person,
      size: size / 2,
      color: AppColors.primary,
    );
    final photoSize = size - 4; // мінус рамка 2 dp з кожного боку

    return ClipOval(
      child: Image.network(
        url,
        width: photoSize,
        height: photoSize,
        fit: BoxFit.cover,
        loadingBuilder: (context, image, progress) {
          return progress == null ? image : Center(child: placeholder);
        },
        errorBuilder: (context, error, stackTrace) {
          return Center(child: placeholder);
        },
      ),
    );
  }
}
