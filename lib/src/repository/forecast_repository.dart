import 'package:climapp_cc20262/src/core/exceptions.dart';
import 'package:climapp_cc20262/src/core/result.dart';
import 'package:climapp_cc20262/src/database/app_database.dart';
import 'package:climapp_cc20262/src/models/forecast_model.dart';
import 'package:flutter/foundation.dart';

abstract class IForecastRepository {
  Future<Result<void>> saveForecast(
    int cityId,
    List<ForecastModel> forecasts, {
    String defaultIconUrl = 'cloud',
  });

  Future<Result<List<ForecastModel>>> getForecast(int cityId, {int days = 7});

  Future<Result<int>> deleteOldForecasts({int daysToKeep = 7});
}

class ForecastRepository implements IForecastRepository {
  ForecastRepository({AppDatabase? database})
      : _db = database ?? AppDatabase();

  final AppDatabase _db;

  @override
  Future<Result<void>> saveForecast(
    int cityId,
    List<ForecastModel> forecasts, {
    String defaultIconUrl = 'cloud',
  }) async {
    try {
      return await _db.upsertForecastDays(cityId, forecasts, defaultIconUrl);
    } catch (e) {
      debugPrint('Erro no ForecastRepository.saveForecast: $e');
      return Result.failure(
        AppDatabaseException('Falha ao salvar repositório de previsão: $e'),
      );
    }
  }

  @override
  Future<Result<List<ForecastModel>>> getForecast(
    int cityId, {
    int days = 7,
  }) async {
    try {
      return await _db.getForecast(cityId, days: days);
    } catch (e) {
      return Result.failure(
        AppDatabaseException('Falha ao buscar previsão por ID: $e'),
      );
    }
  }

  @override
  Future<Result<int>> deleteOldForecasts({int daysToKeep = 7}) async {
    try {
      return await _db.cleanOldForecasts(daysToKeep: daysToKeep);
    } catch (e) {
      return Result.failure(
        AppDatabaseException('Falha ao deletar previsões antigas: $e'),
      );
    }
  }
}
