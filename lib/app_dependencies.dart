import 'data/repositories/auth_repository.dart';
import 'data/repositories/household_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/task_repository.dart';
import 'data/storage/json_storage.dart';
import 'data/storage/key_value_storage.dart';
import 'data/storage/local_list_store.dart';

/// Репозиторії застосунку, зібрані в одному місці.
///
/// У `main()` вони працюють із Firebase та пам'яттю пристрою, а в тестах
/// отримують підроблену автентифікацію й сховища в оперативній пам'яті.
class AppDependencies {
  AppDependencies({
    required this.auth,
    required KeyValueStorage keyValue,
    required JsonStorage json,
    ErrorReporter? reportError,
  }) : profile = AppProfileRepository(auth, keyValue),
       settings = PreferencesSettingsRepository(keyValue),
       tasks = LocalTaskRepository(json, reportError: reportError),
       household = LocalHouseholdRepository(json, reportError: reportError),
       notifications = LocalNotificationRepository(
         json,
         reportError: reportError,
       );

  final AuthRepository auth;
  final ProfileRepository profile;
  final SettingsRepository settings;
  final TaskRepository tasks;
  final HouseholdRepository household;
  final NotificationRepository notifications;
}
