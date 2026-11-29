import 'dart:math' as math;

import 'package:climapp_cc20262/src/controller/map_screen_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({
    this.cityName,
    this.initialPosition,
    super.key,
  });

  final String? cityName;
  final LatLng? initialPosition;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final MapController _mapController;
  late final MapScreenController _controller;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _controller = MapScreenController();

    _controller.fetchUserLocation(
      cityName: widget.cityName,
      initialLat: widget.initialPosition?.latitude,
      initialLng: widget.initialPosition?.longitude,
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05051F),
      appBar: AppBar(
        title: Text(
          widget.cityName != null
              ? 'Mapa — ${widget.cityName}'
              : 'Mapa Interativo de Clima',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF00457D),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.isLoadingLocation) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFF7693FF)),
                  SizedBox(height: 16),
                  Text(
                    'Obtendo localização GPS...',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
            );
          }

          final targetCenter = _controller.userPosition;
          final radians = _controller.isAutoRotateEnabled
              ? (_controller.currentHeading * (math.pi / 180))
              : 0.0;

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: targetCenter,
                  initialZoom: 13.0,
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
                        point: targetCenter,
                        width: 60,
                        height: 60,
                        child: Transform.rotate(
                          angle: radians,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.blueAccent.withValues(alpha: 0.9),
                              border: Border.all(color: Colors.white, width: 2.5),
                              boxShadow: const [
                                BoxShadow(color: Colors.black45, blurRadius: 8),
                              ],
                            ),
                            child: const Icon(
                              Icons.navigation_rounded,
                              color: Colors.white,
                              size: 38,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Aviso de Erro de Localização (se houver)
              if (_controller.locationErrorMessage != null)
                Positioned(
                  top: 16,
                  left: 16,
                  right: 16,
                  child: Material(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.redAccent.withValues(alpha: 0.92),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Text(
                        _controller.locationErrorMessage!,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),

              // Botão Toggle Bússola e Recentralizar
              Positioned(
                bottom: 24,
                right: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'map_screen_reset_north',
                      backgroundColor: const Color(0xFF151538),
                      foregroundColor: Colors.lightBlueAccent,
                      onPressed: () {
                        _mapController.rotate(0.0);
                      },
                      tooltip: 'Voltar ao Norte',
                      child: const Icon(Icons.navigation, size: 20),
                    ),
                    const SizedBox(height: 10),
                    FloatingActionButton.small(
                      heroTag: 'map_screen_recenter',
                      backgroundColor: const Color(0xFF00457D),
                      foregroundColor: Colors.white,
                      onPressed: () {
                        _mapController.move(targetCenter, 13.0);
                      },
                      tooltip: 'Recentralizar',
                      child: const Icon(Icons.my_location),
                    ),
                    const SizedBox(height: 10),
                    FloatingActionButton.extended(
                      heroTag: 'map_screen_toggle_compass',
                      onPressed: () => _controller.toggleAutoRotate(),
                      backgroundColor: const Color(0xFF7693FF),
                      foregroundColor: Colors.black,
                      icon: Icon(
                        _controller.isAutoRotateEnabled
                            ? Icons.explore
                            : Icons.explore_off,
                      ),
                      label: Text(
                        _controller.isAutoRotateEnabled
                            ? 'Bússola Ativa (${_controller.currentHeading.toStringAsFixed(0)}°)'
                            : 'Seta Fixa',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
