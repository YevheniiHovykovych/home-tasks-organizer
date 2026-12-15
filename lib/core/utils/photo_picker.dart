import 'package:image_picker/image_picker.dart';

import '../../data/models/picked_photo.dart';

/// Відкриває галерею чи камеру й повертає зменшене фото або `null`, якщо
/// користувач нічого не вибрав.
///
/// Зменшення до 1280 px і якість 80 % скорочують файл із кількох мегабайтів
/// до сотень кілобайтів.
Future<PickedPhoto?> pickPhoto(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1280,
    imageQuality: 80,
  );
  if (file == null) return null;
  final extension = file.name.split('.').last.toLowerCase();
  return PickedPhoto(
    bytes: await file.readAsBytes(),
    extension: const {'png', 'webp'}.contains(extension) ? extension : 'jpg',
  );
}
