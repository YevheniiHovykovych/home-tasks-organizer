# home_tasks_organizer

Органайзер домашніх справ: створення і розподіл побутових завдань зі строками та статусами виконання (Flutter, Android).

## Середовища (flavors) dev і prod

| | dev | prod |
|---|---|---|
| Назва під іконкою | Органайзер DEV | Органайзер справ |
| Іконка | бурштинова, смуга DEV | стандартна |
| Версія | `1.0.0-dev` | `1.0.0` |
| Логування станів BLoC | увімкнено | вимкнено |
| Позначка середовища в інтерфейсі | є | немає |

Налаштування: `android/app/build.gradle.kts` (product flavors), `android/app/src/<flavor>/res` (назва й іконка), `config/<flavor>.json` (Dart-параметри), `lib/core/config/app_config.dart`.

### Запуск

```bash
flutter run --flavor dev --dart-define-from-file=config/dev.json
flutter run --flavor prod --dart-define-from-file=config/prod.json
```

### Збірка

```bash
flutter build apk --release --flavor dev --dart-define-from-file=config/dev.json
flutter build apk --release --flavor prod --dart-define-from-file=config/prod.json
```

Готові APK: `build/app/outputs/flutter-apk/app-<flavor>-release.apk`.

## CI/CD (GitHub Actions + Firebase App Distribution)

Workflow `.github/workflows/android-ci-cd.yml`: checkout, Java, Flutter, `flutter pub get`, `flutter analyze`, `flutter test`, збірка APK, артефакт, розгортання у Firebase App Distribution.

| Подія | Середовище | Розгортання |
|---|---|---|
| push у `main` | dev | так |
| тег `v*.*.*` | prod | так |
| pull request | dev | ні |
| ручний запуск | dev або prod | так |

Для розгортання потрібен секрет репозиторію `FIREBASE_SERVICE_ACCOUNT` (JSON-ключ сервісного акаунта з роллю Firebase App Distribution Admin) і група тестувальників `testers` у Firebase App Distribution. Без секрету збірка проходить, а крок розгортання пропускається.
