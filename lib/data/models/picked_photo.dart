import 'dart:typed_data';

/// Фото, вибране в галереї чи зроблене камерою: вміст файлу та розширення.
///
/// Передаються байти, а не шлях, тому BLoC-и не залежать від файлової
/// системи й пакета image_picker.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.extension});

  final Uint8List bytes;

  /// Розширення без крапки: `jpg`, `png` або `webp`.
  final String extension;

  String get contentType => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}
