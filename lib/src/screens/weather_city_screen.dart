import 'package:climapp_cc20262/src/enums/enviroments_enum.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:climapp_cc20262/src/screens/map_screen.dart';
import 'package:climapp_cc20262/src/widgets/app_cached_image.dart';
import 'package:climapp_cc20262/src/widgets/country_badge_widget.dart';
import 'package:climapp_cc20262/src/widgets/map_compass_widget.dart';
import 'package:flutter/material.dart';

class WeatherCityScreen extends StatefulWidget {
  const WeatherCityScreen({required this.weatherForecastModel, super.key});

  final WeatherForecastModel weatherForecastModel;

  @override
  State<WeatherCityScreen> createState() => _WeatherCityScreenState();
}

class _WeatherCityScreenState extends State<WeatherCityScreen> {
  final EnviromentEnum envEnum = EnviromentEnum.constants;
  final CarouselController _controller = CarouselController();

  @override
  Widget build(BuildContext context) {
    final model = widget.weatherForecastModel;
    final svgUrl = '${envEnum.IMAGE_URL}${model.conditionSlug}.svg';

    return Scaffold(
      extendBody: true,
      backgroundColor: const Color(0xFF05051F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00457D),
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          model.cityName,
          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_rounded, color: Colors.white),
            tooltip: 'Ver Mapa em Tela Cheia',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => MapScreen(cityName: model.cityName),
                ),
              );
            },
          ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF00457D), Color(0xFF05051F)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Card Clima Hoje
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF4463D5),
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                  boxShadow: [
                    BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Hoje: ${model.date}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                        CountryBadgeWidget(countryCode: model.city.isNotEmpty ? model.city : 'BR'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AppCachedSvgImage(
                      imageUrl: svgUrl,
                      width: 80,
                      height: 80,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${model.temp}°',
                      style: const TextStyle(fontSize: 56, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text(
                      model.description,
                      style: const TextStyle(fontSize: 20, color: Colors.white70),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Icon(
                          Icons.thermostat,
                          color: Colors.redAccent,
                          size: 28,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          "Min/Max:",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            model.forecast.isNotEmpty
                                ? "${model.forecast[0].min}° / ${model.forecast[0].max}°"
                                : "-- / --",
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 18, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Título Seção Previsão Próximos Dias
              const Text(
                'Previsão dos Próximos Dias',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Carousel dos Próximos Dias
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: CarouselView(
                  controller: _controller,
                  itemExtent: 180,
                  shrinkExtent: 160,
                  children: List<Widget>.generate(
                    model.forecast.length,
                    (int index) {
                      final item = model.forecast[index];
                      final moonUrl = "${envEnum.MOON_PHASE_URL}${item.moonPhase}.png";

                      return Container(
                        padding: const EdgeInsets.all(14.0),
                        decoration: BoxDecoration(
                          color: const Color(0xFF05051F).withValues(alpha: 0.85),
                          borderRadius: const BorderRadius.all(Radius.circular(18)),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              item.weekday,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              '(${item.date})',
                              style: const TextStyle(fontSize: 14, color: Colors.white70),
                            ),
                            AppCachedImage(
                              imageUrl: moonUrl,
                              width: 48,
                              height: 48,
                              fallbackIcon: Icons.nights_stay_rounded,
                            ),
                            Text(
                              '${item.min}° / ${item.max}°',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Título Seção Mapa + Bússola
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Localização & Bússola',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MapScreen(cityName: model.cityName),
                        ),
                      );
                    },
                    icon: const Icon(Icons.fullscreen, color: Color(0xFF7693FF), size: 20),
                    label: const Text(
                      'Expandir',
                      style: TextStyle(color: Color(0xFF7693FF), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Mapa Interativo com Orientação por Bússola (preview)
              MapCompassWidget(cityName: model.cityName),

              const SizedBox(height: 16),

              // Botão Destacado para Abrir o Mapa Interativo
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MapScreen(cityName: model.cityName),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7693FF),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.map_rounded),
                  label: const Text(
                    'Abrir Mapa em Tela Cheia',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
