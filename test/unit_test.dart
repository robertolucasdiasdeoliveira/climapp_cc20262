import 'package:climapp_cc20262/src/core/exceptions.dart';
import 'package:climapp_cc20262/src/core/result.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result Pattern Unit Tests', () {
    test('Success returns data and isSuccess is true', () {
      final result = Result.success('Clima Ok');
      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.dataOrNull, equals('Clima Ok'));
      expect(result.exceptionOrNull, isNull);
    });

    test('Failure returns exception and isFailure is true', () {
      final result = Result<String>.failure(
        const NetworkException('Sem conexao'),
      );
      expect(result.isSuccess, isFalse);
      expect(result.isFailure, isTrue);
      expect(result.dataOrNull, isNull);
      expect(result.exceptionOrNull, isA<NetworkException>());
    });

    test('fold correctly routes Success and Failure', () {
      final Result<int> successResult = Result.success(42);
      final value = successResult.fold(
        onSuccess: (data) => data * 2,
        onFailure: (e, msg) => -1,
      );
      expect(value, equals(84));
    });
  });

  group('WeatherForecastModel Defensive Parsing & UV Index Tests', () {
    test('fromJson converts null, numbers and uv_index safely without throwing exceptions', () {
      final jsonMap = {
        'temp': 28,
        'date': '24/10',
        'time': '12:00',
        'condition_code': '27',
        'description': 'Ensolarado',
        'currently': 'dia',
        'city': 'Aracaju, SE',
        'img_id': 27,
        'humidity': 70,
        'cloudiness': 15.5,
        'rain': null,
        'wind_speedy': '10 km/h',
        'wind_direction': 180,
        'wind_cardinal': 'S',
        'sunrise': '05:30',
        'sunset': '17:45',
        'moon_phase': 'full',
        'condition_slug': 'clear_day',
        'city_name': 'Aracaju',
        'timezone': '-03:00',
        'forecast': [
          {
            'date': '25/10',
            'weekday': 'Sex',
            'max': 30,
            'min': 22,
            'humidity': 65,
            'cloudiness': 10,
            'rain': 0,
            'rain_probability': 5,
            'wind_speedy': '12 km/h',
            'uv_index': 8,
            'sunrise': '05:30',
            'sunset': '17:45',
            'moon_phase': 'full',
            'description': 'Ensolarado',
            'condition': 'clear_day',
          }
        ]
      };

      final model = WeatherForecastModel.fromJson(jsonMap);

      expect(model.cityName, equals('Aracaju'));
      expect(model.temp, equals(28));
      expect(model.rain, equals(0.0));
      expect(model.forecast.length, equals(1));
      expect(model.forecast.first.weekday, equals('Sex'));
      expect(model.forecast.first.min, equals(22));
      expect(model.forecast.first.uvIndex, equals(8));
    });
  });
}
