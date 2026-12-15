import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../data/profile_photos.dart';

/// Що вибрав користувач у панелі фото.
sealed class PhotoChoice {
  const PhotoChoice();
}

/// Готове посилання на зображення.
final class PhotoUrlChoice extends PhotoChoice {
  const PhotoUrlChoice(this.url);

  final String url;
}

/// Фото з пристрою: галерея або камера.
final class PhotoSourceChoice extends PhotoChoice {
  const PhotoSourceChoice(this.source);

  final ImageSource source;
}

/// Нижня панель вибору фото профілю: галерея, камера, готові аватари або
/// власне HTTPS-посилання з попереднім переглядом.
///
/// Повертає [PhotoChoice] через `Navigator.pop` або `null`,
/// якщо користувач закрив панель без вибору.
class PhotoPickerSheet extends StatefulWidget {
  const PhotoPickerSheet({super.key, this.currentUrl});

  final String? currentUrl;

  static Future<PhotoChoice?> show(BuildContext context, {String? currentUrl}) {
    return showModalBottomSheet<PhotoChoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => PhotoPickerSheet(currentUrl: currentUrl),
    );
  }

  @override
  State<PhotoPickerSheet> createState() => _PhotoPickerSheetState();
}

class _PhotoPickerSheetState extends State<PhotoPickerSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.currentUrl ?? '');
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _apply() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(
      context,
    ).pop<PhotoChoice>(PhotoUrlChoice(_urlController.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final url = _urlController.text.trim();
    final previewUrl = Validators.httpsUrl(url) == null ? url : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.l,
        0,
        AppSpacing.l,
        AppSpacing.l + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.m,
            children: [
              const Text('Фото профілю', style: AppTextStyles.title),
              Row(
                spacing: AppSpacing.m,
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'З галереї',
                      onPressed: () => Navigator.of(context).pop<PhotoChoice>(
                        const PhotoSourceChoice(ImageSource.gallery),
                      ),
                    ),
                  ),
                  Expanded(
                    child: SecondaryButton(
                      label: 'Камера',
                      onPressed: () => Navigator.of(context).pop<PhotoChoice>(
                        const PhotoSourceChoice(ImageSource.camera),
                      ),
                    ),
                  ),
                ],
              ),
              const Text('або готовий аватар', style: AppTextStyles.lead),
              Wrap(
                spacing: AppSpacing.m,
                runSpacing: AppSpacing.m,
                children: [
                  for (final preset in presetProfilePhotos)
                    _PresetAvatar(
                      url: preset,
                      selected: preset == url,
                      onTap: () => setState(() => _urlController.text = preset),
                    ),
                ],
              ),
              const Text(
                'або вставте власне посилання',
                style: AppTextStyles.lead,
              ),
              AppTextField(
                label: 'Посилання на зображення (https://…)',
                controller: _urlController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                validator: Validators.httpsUrl,
                onChanged: (_) => setState(() {}),
                onSubmitted: _apply,
              ),
              Row(
                spacing: AppSpacing.m,
                children: [
                  UserAvatar(
                    size: 72,
                    imageUrl: previewUrl,
                    child: const Icon(
                      Icons.person,
                      size: 36,
                      color: AppColors.primary,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Попередній перегляд з’являється, коли посилання '
                      'коректне.',
                      style: AppTextStyles.bodyMuted,
                    ),
                  ),
                ],
              ),
              PrimaryButton(label: 'Застосувати', onPressed: _apply),
              SecondaryButton(
                label: 'Скасувати',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Готовий аватар зі списку: вибраний позначається рамкою.
class _PresetAvatar extends StatelessWidget {
  const _PresetAvatar({
    required this.url,
    required this.selected,
    required this.onTap,
  });

  final String url;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: UserAvatar(size: 52, imageUrl: url),
      ),
    );
  }
}
