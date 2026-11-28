import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:climapp_cc20262/src/core/exceptions.dart';
import 'package:climapp_cc20262/src/core/result.dart';
import 'package:climapp_cc20262/src/enums/enviroments_enum.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class WeatherService {
  Future<Result<List<WeatherForecastModel>>> getWeatherForecast(
    List<String> listCitySearch,
  ) async {
    final enumEnv = EnviromentEnum.constants;
    final List<WeatherForecastModel> listCity = [];

    try {
      for (var city in listCitySearch) {
        final uri =
            '${enumEnv.API_BASE_URL}?key=${enumEnv.API_KEY}&city_name=$city';

        final response = await http
            .get(Uri.parse(uri))
            .timeout(
              const Duration(seconds: 8),
              onTimeout: () {
                throw TimeoutException('Tempo limite de conexão excedido.');
              },
            );

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final body = jsonDecode(response.body);
          if (body is Map<String, dynamic> && body.containsKey('results')) {
            final jsonDecoded = body['results'] as Map<String, dynamic>;
            final model = WeatherForecastModel.fromJson(jsonDecoded);
            listCity.add(model);
          } else {
            return Result.failure(
              const ParseException('Estrutura de dados recebida inválida.'),
            );
          }
        } else {
          return Result.failure(
            ServerException(
              'Erro na API HGBrasil. Código: ${response.statusCode}',
              response.statusCode,
            ),
          );
        }
      }
      return Result.success(listCity);
    } on TimeoutException catch (e) {
      return Result.failure(NetworkException(e.message ?? 'Timeout na conexão.'));
    } on SocketException catch (_) {
      return Result.failure(
        const NetworkException('Sem conexão com a internet. Verifique sua rede.'),
      );
    } on http.ClientException catch (_) {
      return Result.failure(
        const NetworkException('Erro de comunicação de rede.'),
      );
    } on FormatException catch (_) {
      return Result.failure(
        const ParseException('Erro ao decodificar dados da previsão.'),
      );
    } catch (e) {
      debugPrint('Erro inesperado no WeatherService: $e');
      return Result.failure(
        NetworkException('Falha de conexão com a rede: $e'),
      );
    }
  }

  /// Busca a previsão do tempo com base nas coordenadas GPS (latitude e longitude)
  Future<Result<WeatherForecastModel>> getWeatherByCoordinates(
    double lat,
    double lon,
  ) async {
    final enumEnv = EnviromentEnum.constants;
    try {
      final uri =
          '${enumEnv.API_BASE_URL}?key=${enumEnv.API_KEY}&lat=$lat&lon=$lon';

      final response = await http
          .get(Uri.parse(uri))
          .timeout(
            const Duration(seconds: 8),
            onTimeout: () {
              throw TimeoutException('Tempo limite de conexão excedido.');
            },
          );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body);
        if (body is Map<String, dynamic> && body.containsKey('results')) {
          final jsonDecoded = body['results'] as Map<String, dynamic>;
          final model = WeatherForecastModel.fromJson(jsonDecoded);
          return Result.success(model);
        } else {
          return Result.failure(
            const ParseException('Estrutura de dados recebida inválida.'),
          );
        }
      } else {
        return Result.failure(
          ServerException(
            'Erro na API HGBrasil. Código: ${response.statusCode}',
            response.statusCode,
          ),
        );
      }
    } on TimeoutException catch (e) {
      return Result.failure(NetworkException(e.message ?? 'Timeout na conexão.'));
    } on SocketException catch (_) {
      return Result.failure(
        const NetworkException('Sem conexão com a internet.'),
      );
    } catch (e) {
      return Result.failure(
        NetworkException('Erro ao buscar clima por GPS: $e'),
      );
    }
  }
}
