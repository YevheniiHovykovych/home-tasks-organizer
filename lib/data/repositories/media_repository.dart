import '../models/picked_photo.dart';

/// Помилка хмарного сховища файлів із текстом для користувача.
class MediaException implements Exception {
  const MediaException(this.message);

  final String message;

  @override
  String toString() => 'MediaException: $message';
}

/// Завантаження медіафайлів у хмарне сховище.
abstract interface class MediaRepository {
  /// Завантажує [photo] у теку [folder] і повертає публічне посилання.
  Future<String> upload({required String folder, required PickedPhoto photo});
}
