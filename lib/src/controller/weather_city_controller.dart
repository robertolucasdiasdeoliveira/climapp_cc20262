import 'dart:async';

import 'package:climapp_cc20262/src/core/result.dart';
import 'package:climapp_cc20262/src/database/app_database.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:climapp_cc20262/src/repository/forecast_repository.dart';
import 'package:climapp_cc20262/src/services/weather_service.dart';
import 'package:flutter/material.dart';

class WeatherCityController extends ChangeNotifier {
  WeatherCityController({
    required this.weatherService,
    IForecastRepository? forecastRepository,
    AppDatabase? database,
  })  : _forecastRepo = forecastRepository ?? ForecastRepository(),
        _db = database ?? AppDatabase();

  final WeatherService weatherService;
  final IForecastRepository _forecastRepo;
  final AppDatabase _db;

  WeatherForecastModel? weatherModel;
  bool isLoading = false;
  bool isOfflineData = false;
  String errorMessage = '';

  /// Carrega os detalhes de previsão de uma cidade específica
  Future<void> loadWeatherForCity(String cityName, {WeatherForecastModel? initialData}) async {
    if (initialData != null) {
      weatherModel = initialData;
    }

    isLoading = true;
    errorMessage = '';
    notifyListeners();

    // 1. Tentar buscar dados atualizados da API remote
    final apiResult = await weatherService.getWeatherForecast([cityName]);

    switch (apiResult) {
      case Success(data: final models):
        if (models.isNotEmpty) {
          weatherModel = models.first;
          isOfflineData = false;
          errorMessage = '';

          // Salvar em background (unawaited) no SQLite local
          unawaited(_saveToCacheInBackground(models.first));
        } else {
          await _loadFromLocalDatabase(cityName);
        }
        break;

      case Failure(message: final msg):
        debugPrint('Falha ao buscar cidade $cityName online: $msg. Tentando carregar dados offline...');
        await _loadFromLocalDatabase(cityName);
        break;
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> _saveToCacheInBackground(WeatherForecastModel model) async {
    await _db.saveCityWeather(model);
    await _forecastRepo.deleteOldForecasts(daysToKeep: 7);
  }

  Future<void> _loadFromLocalDatabase(String cityName) async {
    final cacheResult = await _db.getCachedCitiesWeather();

    switch (cacheResult) {
      case Success(data: final cachedCities):
        final matching = cachedCities.where(
          (c) => c.cityName.toLowerCase() == cityName.toLowerCase(),
        );

        if (matching.isNotEmpty) {
          weatherModel = matching.first;
          isOfflineData = true;
          errorMessage = '';
        } else if (weatherModel == null) {
          errorMessage = 'Sem conexão com a internet e sem dados salvos para $cityName.';
        }
        break;

      case Failure():
        if (weatherModel == null) {
          errorMessage = 'Sem conexão e falha ao acessar o armazenamento local.';
        }
        break;
    }
  }
}
