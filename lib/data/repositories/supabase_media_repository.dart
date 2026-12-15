import 'package:storage_client/storage_client.dart';

import '../../core/config/supabase_config.dart';
import '../models/picked_photo.dart';
import '../services/crash_service.dart';
import 'media_repository.dart';

/// Реалізація [MediaRepository] на Supabase Storage (офіційний пакет
/// `storage_client`).
class SupabaseMediaRepository implements MediaRepository {
  SupabaseMediaRepository({SupabaseStorageClient? client})
    : _client =
          client ??
          SupabaseStorageClient('${SupabaseConfig.url}/storage/v1', {
            'apikey': SupabaseConfig.publishableKey,
            'Authorization': 'Bearer ${SupabaseConfig.publishableKey}',
          });

  final SupabaseStorageClient _client;

  @override
  Future<String> upload({
    required String folder,
    required PickedPhoto photo,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      throw const MediaException('Хмарне сховище ще не налаштоване');
    }
    // Унікальне ім'я файлу: час завантаження в мілісекундах.
    final path =
        '$folder/${DateTime.now().millisecondsSinceEpoch}.${photo.extension}';
    final bucket = _client.from(SupabaseConfig.bucket);
    try {
      await bucket.uploadBinary(
        path,
        photo.bytes,
        fileOptions: FileOptions(contentType: photo.contentType),
      );
      return bucket.getPublicUrl(path);
    } on StorageException catch (error) {
      throw MediaException('Сховище відхилило файл: ${error.message}');
    } catch (error, stackTrace) {
      await CrashService.recordNonFatal(
        error,
        stackTrace,
        reason: 'MediaRepository.upload',
      );
      throw const MediaException(
        "Не вдалося завантажити фото. Перевірте з'єднання з інтернетом",
      );
    }
  }
}
