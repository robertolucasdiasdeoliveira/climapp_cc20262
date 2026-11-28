import 'dart:async';

import 'package:climapp_cc20262/src/core/result.dart';
import 'package:climapp_cc20262/src/database/app_database.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:climapp_cc20262/src/repository/forecast_repository.dart';
import 'package:climapp_cc20262/src/services/device_info_service.dart';
import 'package:climapp_cc20262/src/services/weather_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class ListCityController extends ChangeNotifier {
  ListCityController({
    required this.deviceInfoService,
    required this.weatherService,
    IForecastRepository? forecastRepository,
    AppDatabase? database,
  })  : _forecastRepo = forecastRepository ?? ForecastRepository(),
        _db = database ?? AppDatabase() {
    _initConnectivityListener();
  }

  final WeatherService weatherService;
  final DeviceInfoService deviceInfoService;
  final IForecastRepository _forecastRepo;
  final AppDatabase _db;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  String _deviceCountry = '';
  String get deviceCountry => _deviceCountry;

  List<WeatherForecastModel> allCities = [];
  List<WeatherForecastModel> filteredCities = [];
  bool isLoading = true;
  bool isGpsLoading = false;
  String errorMessage = '';
  bool isOfflineData = false;

  final listCitySearch = [
    'Aracaju,SE',
    'Itabaiana,SE',
    'Carira,SE',
    'xique-Xique,BA',
  ];

  Future<void> loadCities() async {
    isLoading = true;
    errorMessage = '';
    isOfflineData = false;
    notifyListeners();

    _deviceCountry = await deviceInfoService.getDeviceCountry();

    final result = await weatherService.getWeatherForecast(listCitySearch);

    switch (result) {
      case Success(data: final cities):
        allCities = cities;
        filteredCities = List.from(allCities);
        errorMessage = '';
        isOfflineData = false;

        // Salvar os próximos 5-7 dias de previsão no repositório em background (unawaited)
        _saveToCacheInBackground(cities);
        break;

      case Failure(message: final msg):
        debugPrint('Erro na busca online: $msg. Tentando carregar do cache...');
        await _loadFromOfflineCache(fallbackError: msg);
        break;
    }

    isLoading = false;
    notifyListeners();
  }

  /// Obtém a localização GPS atual do aparelho e busca a previsão do tempo para as coordenadas
  Future<void> loadWeatherByCurrentLocation() async {
    isGpsLoading = true;
    notifyListeners();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        errorMessage = 'Serviço de localização GPS desativado no aparelho.';
        isGpsLoading = false;
        notifyListeners();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          errorMessage = 'Permissão de GPS negada pelo usuário.';
          isGpsLoading = false;
          notifyListeners();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        errorMessage = 'Permissão de GPS permanentemente negada nas configurações.';
        isGpsLoading = false;
        notifyListeners();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      final gpsResult = await weatherService.getWeatherByCoordinates(
        position.latitude,
        position.longitude,
      );

      switch (gpsResult) {
        case Success(data: final model):
          // Adiciona ou substitui a cidade da localização atual no topo
          allCities.removeWhere(
            (c) => c.cityName.toLowerCase() == model.cityName.toLowerCase(),
          );
          allCities.insert(0, model);
          filteredCities = List.from(allCities);
          errorMessage = '';
          isOfflineData = false;

          _saveToCacheInBackground([model]);
          break;

        case Failure(message: final msg):
          errorMessage = msg;
          break;
      }
    } catch (e) {
      errorMessage = 'Erro ao obter localização GPS: $e';
    } finally {
      isGpsLoading = false;
      notifyListeners();
    }
  }

  /// Salva as previsões em background via ForecastRepository no SQLite local
  void _saveToCacheInBackground(List<WeatherForecastModel> cities) {
    unawaited(Future.microtask(() async {
      for (final city in cities) {
        await _db.saveCityWeather(city);
      }
      // Deletar previsões antigas (> 7 dias) via ForecastRepository
      await _forecastRepo.deleteOldForecasts(daysToKeep: 7);
    }));
  }

  /// Carrega previsões salvas no SQLite em caso de offline/falha de rede
  Future<void> _loadFromOfflineCache({required String fallbackError}) async {
    final cacheResult = await _db.getCachedCitiesWeather();

    switch (cacheResult) {
      case Success(data: final cachedCities):
        if (cachedCities.isNotEmpty) {
          allCities = cachedCities;
          filteredCities = List.from(allCities);
          isOfflineData = true;
          errorMessage = '';
        } else {
          errorMessage = fallbackError;
        }
        break;
      case Failure():
        errorMessage = fallbackError;
        break;
    }
  }

  void filterCities(String query) {
    if (query.isEmpty) {
      filteredCities = List.from(allCities);
    } else {
      filteredCities = allCities
          .where(
            (city) =>
                city.cityName.toLowerCase().contains(query.toLowerCase()),
          )
          .toList();
    }
    notifyListeners();
  }

  void _initConnectivityListener() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      final isOffline =
          results.contains(ConnectivityResult.none) || results.isEmpty;
      if (isOffline) {
        if (allCities.isEmpty) {
          errorMessage = 'Sem conexão com a internet. Verifique sua rede.';
          notifyListeners();
        }
      } else {
        // Se a conexão com a internet voltou, recarrega os dados online para desativar o modo offline
        if ((isOfflineData || errorMessage.isNotEmpty) && !isLoading) {
          loadCities();
        }
      }
    });
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
