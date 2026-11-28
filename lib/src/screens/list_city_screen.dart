import 'package:climapp_cc20262/src/controller/list_city_controller.dart';
import 'package:climapp_cc20262/src/screens/map_screen.dart';
import 'package:climapp_cc20262/src/screens/no_connection_screen.dart';
import 'package:climapp_cc20262/src/screens/weather_city_screen.dart';
import 'package:climapp_cc20262/src/widgets/city_tile_widget.dart';
import 'package:climapp_cc20262/src/widgets/country_badge_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ListCityScreen extends StatefulWidget {
  const ListCityScreen({super.key});

  @override
  State<ListCityScreen> createState() => _ListCityScreenState();
}

class _ListCityScreenState extends State<ListCityScreen> {
  final TextEditingController textController = TextEditingController();

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ListCityController>(
      builder: (context, controller, child) {
        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'open_map_fab_list',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MapScreen(),
                ),
              );
            },
            backgroundColor: const Color(0xFF7693FF),
            foregroundColor: Colors.black,
            icon: const Icon(Icons.map_rounded),
            label: const Text(
              'Abrir Mapa Interativo',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: <Color>[Color(0xFF00457D), Color(0xFF05051F)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 16),

                    // Cabeçalho com Título e Indicador do País do Dispositivo (MethodChannel)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Climapp',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            const Text(
                              'Dispositivo: ',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            CountryBadgeWidget(
                              countryCode: controller.deviceCountry.isNotEmpty &&
                                      controller.deviceCountry != 'Deu Ruim'
                                  ? controller.deviceCountry
                                  : 'BR',
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Campo de Pesquisa
                    TextField(
                      style: const TextStyle(color: Colors.white),
                      controller: textController,
                      onChanged: (query) {
                        context.read<ListCityController>().filterCities(query);
                      },
                      decoration: const InputDecoration(
                        fillColor: Color(0x15FFFFFF),
                        filled: true,
                        hintText: 'Digite uma cidade',
                        hintStyle: TextStyle(color: Colors.white70),
                        suffixIcon: Icon(Icons.search, color: Colors.white),
                        border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.all(Radius.circular(30)),
                        ),
                      ),
                    ),

                    if (controller.isOfflineData) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.orangeAccent),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.offline_pin_rounded,
                              color: Colors.orangeAccent,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Modo Offline — Exibindo dados em cache',
                              style: TextStyle(
                                color: Colors.orangeAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Conteúdo com Transição Suave (AnimatedSwitcher)
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        child: _buildContent(controller),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(ListCityController controller) {
    if (controller.isLoading) {
      return const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (controller.errorMessage.isNotEmpty && controller.filteredCities.isEmpty) {
      return const NoConnectionScreen(key: ValueKey('error'));
    }

    return RefreshIndicator(
      key: const ValueKey('content'),
      onRefresh: () async {
        await context.read<ListCityController>().loadCities();
      },
      child: ListView.builder(
        itemCount: controller.filteredCities.length,
        itemBuilder: (context, index) {
          final city = controller.filteredCities[index];
          return CityTileWidget(
            cityName: city.cityName,
            icon: city.conditionSlug,
            temperature: city.temp,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => WeatherCityScreen(
                    weatherForecastModel: city,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
