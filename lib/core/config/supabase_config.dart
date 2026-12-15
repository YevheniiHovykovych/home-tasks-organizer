/// Дані проєкту Supabase (кнопка Connect або Project Settings → API Keys).
///
/// Publishable key призначений для клієнтських застосунків і не є
/// таємницею: що саме можна робити з файлами, визначають політики Storage.
/// Секретний ключ (`sb_secret_...`) у застосунок вставляти НЕ МОЖНА.
class SupabaseConfig {
  SupabaseConfig._();

  /// Адреса проєкту виду `https://abcdefgh.supabase.co`.
  static const String url = 'https://eokpggmxohyygltoupjw.supabase.co';

  /// Ключ виду `sb_publishable_...`.
  static const String publishableKey = 'sb_publishable_a3KhB-emKlLGawXDrrSb3g_HHLQfu68';

  /// Назва публічного бакета.
  static const String bucket = 'media';

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
