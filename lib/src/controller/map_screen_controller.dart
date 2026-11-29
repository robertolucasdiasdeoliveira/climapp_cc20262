import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class MapScreenController extends ChangeNotifier {
  MapScreenController() {
    _initCompass();
  }

  StreamSubscription<CompassEvent>? _compassSubscription;

  double currentHeading = 0.0;
  bool isAutoRotateEnabled = true;
  bool hasCompassSensor = true;

  bool isLoadingLocation = true;
  LatLng userPosition = const LatLng(-10.9472, -37.0731); // Padrão (Aracaju, SE)
  String? locationErrorMessage;

  DateTime _lastCompassUpdate = DateTime.now();

  /// Coordenadas mapeadas por cidade para alinhamento inicial perfeito
  static const Map<String, LatLng> _knownCityCoords = {
    'Aracaju,SE': LatLng(-10.9472, -37.0731),
    'Aracaju': LatLng(-10.9472, -37.0731),
    'Itabaiana,SE': LatLng(-10.6853, -37.4264),
    'Itabaiana': LatLng(-10.6853, -37.4264),
    'Carira,SE': LatLng(-10.5369, -37.7006),
    'Carira': LatLng(-10.5369, -37.7006),
    'Xique-Xique,BA': LatLng(-10.8236, -42.7311),
    'xique-Xique,BA': LatLng(-10.8236, -42.7311),
    'Xique-Xique': LatLng(-10.8236, -42.7311),
  };

  /// Obtém a localização GPS do dispositivo ou aplica o centro da cidade fornecida
  Future<void> fetchUserLocation({String? cityName, double? initialLat, double? initialLng}) async {
    isLoadingLocation = true;
    locationErrorMessage = null;
    notifyListeners();

    if (cityName != null && _knownCityCoords.containsKey(cityName)) {
      userPosition = _knownCityCoords[cityName]!;
    } else if (initialLat != null && initialLng != null) {
      userPosition = LatLng(initialLat, initialLng);
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        locationErrorMessage = 'O serviço de localização GPS está desativado no aparelho.';
        isLoadingLocation = false;
        notifyListeners();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          locationErrorMessage = 'Permissão de localização negada pelo usuário.';
          isLoadingLocation = false;
          notifyListeners();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        locationErrorMessage = 'Permissão de localização permanentemente negada nas configurações.';
        isLoadingLocation = false;
        notifyListeners();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );

      userPosition = LatLng(position.latitude, position.longitude);
      locationErrorMessage = null;
    } catch (e) {
      debugPrint('Aviso ao obter GPS: $e');
    } finally {
      isLoadingLocation = false;
      notifyListeners();
    }
  }

  /// Escuta as atualizações do sensor de bússola com throttle de performance
  void _initCompass() {
    try {
      _compassSubscription = FlutterCompass.events?.listen((event) {
        final heading = event.heading;
        if (heading != null) {
          final now = DateTime.now();
          final delta = (heading - currentHeading).abs();
          // Throttle: atualiza se passou >60ms ou variação >1.5°
          if (now.difference(_lastCompassUpdate).inMilliseconds > 60 || delta > 1.5) {
            _lastCompassUpdate = now;
            currentHeading = heading;
            hasCompassSensor = true;
            notifyListeners();
          }
        } else {
          hasCompassSensor = false;
          notifyListeners();
        }
      }, onError: (error) {
        hasCompassSensor = false;
        notifyListeners();
      });
    } catch (_) {
      hasCompassSensor = false;
      notifyListeners();
    }
  }

  /// Alterna o modo de rotação automática do marcador pela bússola
  void toggleAutoRotate() {
    isAutoRotateEnabled = !isAutoRotateEnabled;
    notifyListeners();
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    super.dispose();
  }
}
