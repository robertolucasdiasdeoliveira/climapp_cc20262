import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Gerenciador de cache customizado para imagens de clima e bússola/mapa.
/// Mantém as imagens em cache por 7 dias e limita até 200 objetos.
class AppCacheManager {
  static const key = 'climapp_custom_cache_key';

  static final CacheManager instance = CacheManager(
    Config(
      key,
      stalePeriod: const Duration(days: 7),
      maxNrOfCacheObjects: 200,
      repo: JsonCacheInfoRepository(databaseName: key),
      fileService: HttpFileService(),
    ),
  );
}
