/// Функції перевірки значень полів форм для `TextFormField.validator`.
///
/// Кожна функція повертає `null`, якщо значення коректне, або текст
/// помилки, який `Form` покаже під полем. Це лише локальна перевірка
/// формату: помилки Firebase (пошта вже зайнята, невірний пароль тощо)
/// приходять пізніше й обробляються в `AuthRepository`.
class Validators {
  Validators._();

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _phonePattern = RegExp(r'^\+380\d{9}$');
  static final RegExp _invitePattern = RegExp(r'^[A-Z0-9]{4}-[A-Z0-9]{3}$');
  static final RegExp _letterPattern = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digitPattern = RegExp(r'\d');

  /// Ім'я користувача: обов'язкове, від 2 до 50 символів.
  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return "Введіть ім'я";
    if (text.length < 2) return "Ім'я має містити щонайменше 2 символи";
    if (text.length > 50) return "Ім'я надто довге (не більше 50 символів)";
    return null;
  }

  /// Електронна пошта: обов'язкова, у форматі `назва@домен.зона`.
  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введіть електронну пошту';
    if (!_emailPattern.hasMatch(text)) {
      return 'Введіть коректну адресу електронної пошти';
    }
    return null;
  }

  /// Пароль під час реєстрації та зміни: від 8 символів, літери й цифри.
  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Введіть пароль';
    if (text.length < 8) return 'Пароль має містити щонайменше 8 символів';
    if (!_letterPattern.hasMatch(text) || !_digitPattern.hasMatch(text)) {
      return 'Пароль має містити літери та цифри';
    }
    return null;
  }

  /// Пароль на екрані входу: лише наявність (правила складності діють
  /// під час реєстрації, а правильність перевіряє Firebase).
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Введіть пароль';
    return null;
  }

  /// Підтвердження пароля має збігатися з [password].
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Підтвердьте пароль';
    if (value != password) return 'Паролі не збігаються';
    return null;
  }

  /// Новий пароль має відрізнятися від поточного ([currentPassword]).
  static String? differentFrom(String? value, String currentPassword) {
    if (value != null && value.isNotEmpty && value == currentPassword) {
      return 'Новий пароль має відрізнятися від поточного';
    }
    return null;
  }

  /// Телефон необов'язковий; якщо вказано — формат `+380XXXXXXXXX`.
  static String? phone(String? value) {
    final text = (value ?? '').replaceAll(RegExp(r'[\s\-()]'), '');
    if (text.isEmpty) return null;
    if (!_phonePattern.hasMatch(text)) {
      return 'Вкажіть телефон у форматі +380XXXXXXXXX';
    }
    return null;
  }

  /// Посилання на фото профілю: лише безпечний протокол HTTPS.
  static String? httpsUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Вставте посилання на зображення';
    if (text.length > 2000) return 'Посилання надто довге';
    final uri = Uri.tryParse(text);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        !uri.host.contains('.')) {
      return 'Посилання має починатися з https://';
    }
    return null;
  }

  /// Назва домогосподарства: від 3 до 40 символів.
  static String? householdName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введіть назву домогосподарства';
    if (text.length < 3) return 'Назва має містити щонайменше 3 символи';
    if (text.length > 40) return 'Назва надто довга (не більше 40 символів)';
    return null;
  }

  /// Код запрошення виду `A7K9-QX2` (регістр не важливий).
  static String? inviteCode(String? value) {
    final text = value?.trim().toUpperCase() ?? '';
    if (text.isEmpty) return 'Введіть код запрошення';
    if (!_invitePattern.hasMatch(text)) return 'Код має вигляд A7K9-QX2';
    return null;
  }

  /// Назва завдання: від 3 до 80 символів.
  static String? taskTitle(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введіть назву завдання';
    if (text.length < 3) return 'Назва має містити щонайменше 3 символи';
    if (text.length > 80) return 'Назва надто довга (не більше 80 символів)';
    return null;
  }

  /// Опис завдання необов'язковий, але не довший за 300 символів.
  static String? taskDescription(String? value) {
    if ((value?.trim().length ?? 0) > 300) {
      return 'Опис надто довгий (не більше 300 символів)';
    }
    return null;
  }
}
