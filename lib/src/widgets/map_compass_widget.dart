import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class MapCompassWidget extends StatefulWidget {
  const MapCompassWidget({
    required this.cityName,
    this.initialLat,
    this.initialLng,
    super.key,
  });

  final String cityName;
  final double? initialLat;
  final double? initialLng;

  @override
  State<MapCompassWidget> createState() => _MapCompassWidgetState();
}

class _MapCompassWidgetState extends State<MapCompassWidget> {
  late final MapController _mapController;
  StreamSubscription<CompassEvent>? _compassSubscription;

  double _heading = 0.0;
  bool _hasCompassSensor = true;
  LatLng _currentLocation = const LatLng(-10.9472, -37.0731); // Padrão (Aracaju)

  // Otimização de performance (Throttle de atualizações da bússola)
  DateTime _lastUpdate = DateTime.now();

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

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _resolveInitialLocation();
    _initCompassListener();
  }

  Future<void> _resolveInitialLocation() async {
    if (_knownCityCoords.containsKey(widget.cityName)) {
      _currentLocation = _knownCityCoords[widget.cityName]!;
    } else if (widget.initialLat != null && widget.initialLng != null) {
      _currentLocation = LatLng(widget.initialLat!, widget.initialLng!);
    }

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 4),
          ),
        ).catchError((_) => Position(
              longitude: _currentLocation.longitude,
              latitude: _currentLocation.latitude,
              timestamp: DateTime.now(),
              accuracy: 0,
              altitude: 0,
              altitudeAccuracy: 0,
              heading: 0,
              headingAccuracy: 0,
              speed: 0,
              speedAccuracy: 0,
            ));

        if (mounted) {
          setState(() {
            _currentLocation = LatLng(position.latitude, position.longitude);
          });
        }
      }
    } catch (_) {
      // Fallback gracioso caso permissão negada
    }
  }

  void _initCompassListener() {
    try {
      _compassSubscription = FlutterCompass.events?.listen((event) {
        if (!mounted) return;
        final heading = event.heading;

        if (heading != null) {
          final now = DateTime.now();
          // Throttle de performance: só redesenha se passou mais de 60ms ou alteração > 1.5 graus
          final deltaAngle = (heading - _heading).abs();
          if (now.difference(_lastUpdate).inMilliseconds > 60 || deltaAngle > 1.5) {
            _lastUpdate = now;
            setState(() {
              _heading = heading;
              _hasCompassSensor = true;
            });
          }
        } else {
          if (_hasCompassSensor) {
            setState(() {
              _hasCompassSensor = false;
            });
          }
        }
      }, onError: (e) {
        if (mounted) {
          setState(() {
            _hasCompassSensor = false;
          });
        }
      });
    } catch (_) {
      _hasCompassSensor = false;
    }
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radians = (_heading * (math.pi / 180));

    return Container(
      height: 290,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24, width: 1.5),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation,
              initialZoom: 12.0,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'br.dev.yago.climapp',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentLocation,
                    width: 60,
                    height: 60,
                    child: Transform.rotate(
                      angle: radians,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.blueAccent.withValues(alpha: 0.85),
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: const [
                            BoxShadow(color: Colors.black38, blurRadius: 6),
                          ],
                        ),
                        child: const Icon(
                          Icons.navigation_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Indicador de Bússola & Status dos Sensores
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _hasCompassSensor ? Icons.explore : Icons.explore_off,
                    color: _hasCompassSensor ? Colors.lightBlueAccent : Colors.orangeAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _hasCompassSensor
                        ? '${_heading.toStringAsFixed(0)}°'
                        : 'Sem Bússola (Norte Fixo)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Botões de Ação: Voltar ao Norte e Recentralizar
          Positioned(
            bottom: 12,
            right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Botão "Voltar ao Norte"
                FloatingActionButton.small(
                  heroTag: 'reset_north_btn_${widget.cityName}',
                  backgroundColor: const Color(0xFF151538),
                  foregroundColor: Colors.lightBlueAccent,
                  onPressed: () {
                    _mapController.rotate(0.0);
                  },
                  tooltip: 'Voltar ao Norte',
                  child: const Icon(Icons.navigation, size: 20),
                ),
                const SizedBox(height: 8),
                // Botão "Recentralizar Marcador"
                FloatingActionButton.small(
                  heroTag: 'recenter_btn_${widget.cityName}',
                  backgroundColor: const Color(0xFF00457D),
                  foregroundColor: Colors.white,
                  onPressed: () {
                    _mapController.move(_currentLocation, 13.0);
                  },
                  tooltip: 'Recentralizar',
                  child: const Icon(Icons.my_location),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
