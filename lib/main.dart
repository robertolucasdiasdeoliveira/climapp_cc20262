import 'package:climapp_cc20262/firebase_options.dart';
import 'package:climapp_cc20262/src/controller/list_city_controller.dart';
import 'package:climapp_cc20262/src/controller/weather_city_controller.dart';
import 'package:climapp_cc20262/src/database/app_database.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:climapp_cc20262/src/repository/forecast_repository.dart';
import 'package:climapp_cc20262/src/screens/weather_city_screen.dart';
import 'package:climapp_cc20262/src/screens/welcome_screen.dart';
import 'package:climapp_cc20262/src/services/device_info_service.dart';
import 'package:climapp_cc20262/src/services/notification_service.dart';
import 'package:climapp_cc20262/src/services/weather_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint("Background Handler ID: ${message.messageId}");
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  final notificationService = NotificationService();
  await notificationService.initialize();

  // Inicializar banco de dados SQLite local
  await AppDatabase().database;

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<WeatherService>(create: (_) => WeatherService()),
        Provider<DeviceInfoService>(create: (_) => DeviceInfoService()),
        Provider<AppDatabase>(create: (_) => AppDatabase()),
        Provider<IForecastRepository>(
          create: (context) => ForecastRepository(
            database: context.read<AppDatabase>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => WeatherCityController(
            weatherService: context.read<WeatherService>(),
            forecastRepository: context.read<IForecastRepository>(),
            database: context.read<AppDatabase>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => ListCityController(
            weatherService: context.read<WeatherService>(),
            deviceInfoService: context.read<DeviceInfoService>(),
            forecastRepository: context.read<IForecastRepository>(),
            database: context.read<AppDatabase>(),
          )..loadCities(),
        ),
      ],
      child: MaterialApp(
        title: 'Climapp',
        navigatorKey: NotificationService().navigatorKey,
        onGenerateRoute: (settings) {
          if (settings.name == '/weather') {
            final args = settings.arguments;
            if (args is WeatherForecastModel) {
              return MaterialPageRoute(
                builder: (_) => WeatherCityScreen(
                  weatherForecastModel: args,
                ),
              );
            }
          }
          return null;
        },
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          textTheme: GoogleFonts.montserratTextTheme(
            Theme.of(context).textTheme,
          ),
        ),
        home: const WelcomeScreen(),
      ),
    );
  }
}
