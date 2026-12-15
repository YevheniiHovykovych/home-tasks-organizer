import 'package:cloud_firestore/cloud_firestore.dart';

/// Перетворює всі `Timestamp` документа (також у вкладених словниках) на
/// [DateTime]. Завдяки цьому моделі даних не залежать від cloud_firestore.
Map<String, dynamic> dartData(Map<String, dynamic> data) {
  return data.map((key, value) => MapEntry(key, _dartValue(value)));
}

Object? _dartValue(Object? value) {
  return switch (value) {
    final Timestamp time => time.toDate(),
    final Map<dynamic, dynamic> map => dartData(Map<String, dynamic>.from(map)),
    _ => value,
  };
}

/// Чекає на підтвердження запису не довше трьох секунд.
///
/// Без мережі Firestore одразу застосовує зміну до локального кешу, а
/// `Future` запису завершується лише після відповіді сервера. Без цього
/// обмеження індикатор завантаження крутився б, доки не з'явиться інтернет.
Future<void> settle(Future<void> write) {
  // then<void> гарантує тип Future<void> незалежно від реалізації плагіна.
  return write
      .then<void>((_) {})
      .timeout(const Duration(seconds: 3), onTimeout: () {});
}
