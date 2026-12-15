import 'data/repositories/auth_repository.dart';
import 'data/repositories/household_repository.dart';
import 'data/repositories/media_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/task_repository.dart';
import 'data/storage/key_value_storage.dart';

/// Репозиторії застосунку, зібрані в одному місці.
///
/// У `main()` передаються реалізації на Firebase та Supabase, а в тестах —
/// підроблені репозиторії в оперативній пам'яті.
class AppDependencies {
  AppDependencies({
    required this.auth,
    required KeyValueStorage keyValue,
    required this.profile,
    required this.tasks,
    required this.household,
    required this.notifications,
    required this.media,
  }) : settings = PreferencesSettingsRepository(keyValue);

  final AuthRepository auth;
  final ProfileRepository profile;
  final SettingsRepository settings;
  final TaskRepository tasks;
  final HouseholdRepository household;
  final NotificationRepository notifications;
  final MediaRepository media;
}
