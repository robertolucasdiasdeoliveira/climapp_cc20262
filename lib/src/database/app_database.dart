import 'package:climapp_cc20262/src/core/exceptions.dart';
import 'package:climapp_cc20262/src/core/result.dart';
import 'package:climapp_cc20262/src/models/forecast_model.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  factory AppDatabase() => _instance;
  AppDatabase._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'climapp_v2.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        // Tabela de cidades
        await db.execute('''
          CREATE TABLE cities (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT UNIQUE NOT NULL,
            country TEXT,
            temp INTEGER,
            description TEXT,
            condition_slug TEXT,
            humidity INTEGER,
            date TEXT,
            updated_at TEXT
          );
        ''');

        // Tabela forecast_days (com uv_index conforme PROMPT 2)
        await db.execute('''
          CREATE TABLE forecast_days (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            city_id INTEGER NOT NULL,
            date TEXT NOT NULL,
            weekday TEXT,
            temp_min INTEGER NOT NULL,
            temp_max INTEGER NOT NULL,
            condition_code TEXT,
            icon_url TEXT,
            humidity INTEGER,
            wind_speed TEXT,
            uv_index INTEGER DEFAULT 0,
            moon_phase TEXT,
            description TEXT,
            created_at TEXT NOT NULL,
            FOREIGN KEY (city_id) REFERENCES cities (id) ON DELETE CASCADE
          );
        ''');

        // Índice composto (city_id, date) para buscas de alta performance
        await db.execute('''
          CREATE INDEX idx_forecast_city_date ON forecast_days (city_id, date);
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE forecast_days ADD COLUMN uv_index INTEGER DEFAULT 0;',
          );
        }
      },
    );
  }

  /// Insere ou atualiza os dados completos de clima e previsão de uma cidade
  Future<Result<void>> saveCityWeather(WeatherForecastModel model) async {
    try {
      final db = await database;
      final now = DateTime.now().toIso8601String();

      await db.transaction((txn) async {
        // Upsert na tabela de cidades
        await txn.rawInsert('''
          INSERT INTO cities (name, country, temp, description, condition_slug, humidity, date, updated_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(name) DO UPDATE SET
            temp = excluded.temp,
            description = excluded.description,
            condition_slug = excluded.condition_slug,
            humidity = excluded.humidity,
            date = excluded.date,
            updated_at = excluded.updated_at
        ''', [
          model.cityName,
          model.city,
          model.temp,
          model.description,
          model.conditionSlug,
          model.humidity,
          model.date,
          now,
        ]);

        // Obter ID da cidade
        final cityResult = await txn.query(
          'cities',
          columns: ['id'],
          where: 'name = ?',
          whereArgs: [model.cityName],
          limit: 1,
        );

        if (cityResult.isNotEmpty) {
          final cityId = cityResult.first['id'] as int;
          await saveForecastDaysTxn(txn, cityId, model.forecast, model.conditionSlug);
        }
      });

      return Result.success(null);
    } catch (e) {
      debugPrint('Erro ao salvar no banco de dados: $e');
      return Result.failure(AppDatabaseException('Falha ao salvar no SQLite: $e'));
    }
  }

  /// Insere ou atualiza a lista de previsões futuras para um `cityId` (transacional)
  Future<void> saveForecastDaysTxn(
    Transaction txn,
    int cityId,
    List<ForecastModel> forecasts,
    String defaultIconUrl,
  ) async {
    final now = DateTime.now().toIso8601String();

    for (final f in forecasts) {
      await txn.rawInsert('''
        INSERT INTO forecast_days (
          city_id, date, weekday, temp_min, temp_max, condition_code,
          icon_url, humidity, wind_speed, uv_index, moon_phase, description, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          temp_min = excluded.temp_min,
          temp_max = excluded.temp_max,
          condition_code = excluded.condition_code,
          icon_url = excluded.icon_url,
          humidity = excluded.humidity,
          wind_speed = excluded.wind_speed,
          uv_index = excluded.uv_index,
          moon_phase = excluded.moon_phase,
          description = excluded.description,
          created_at = excluded.created_at
      ''', [
        cityId,
        f.date,
        f.weekday,
        f.min,
        f.max,
        f.condition,
        defaultIconUrl,
        f.humidity,
        f.windSpeedy,
        f.uvIndex,
        f.moonPhase,
        f.description,
        now,
      ]);
    }
  }

  /// Inserir/Atualizar previsão por cidade
  Future<Result<void>> upsertForecastDays(
    int cityId,
    List<ForecastModel> forecasts,
    String iconUrl,
  ) async {
    try {
      final db = await database;
      await db.transaction((txn) async {
        await saveForecastDaysTxn(txn, cityId, forecasts, iconUrl);
      });
      return Result.success(null);
    } catch (e) {
      return Result.failure(AppDatabaseException('Erro ao salvar previsão futura: $e'));
    }
  }

  /// Buscar previsão por ID da cidade e limite de dias
  Future<Result<List<ForecastModel>>> getForecast(int cityId, {int days = 7}) async {
    try {
      final db = await database;
      final results = await db.query(
        'forecast_days',
        where: 'city_id = ?',
        whereArgs: [cityId],
        orderBy: 'id ASC',
        limit: days,
      );

      final list = results.map((f) {
        return ForecastModel(
          date: f['date'] as String? ?? '',
          weekday: f['weekday'] as String? ?? '',
          max: f['temp_max'] as int? ?? 0,
          min: f['temp_min'] as int? ?? 0,
          humidity: f['humidity'] as int? ?? 0,
          cloudiness: 0.0,
          rain: 0.0,
          rainProbability: 0,
          windSpeedy: f['wind_speed'] as String? ?? '',
          sunrise: '',
          sunset: '',
          moonPhase: f['moon_phase'] as String? ?? 'full',
          description: f['description'] as String? ?? '',
          condition: f['condition_code'] as String? ?? 'cloud',
          uvIndex: f['uv_index'] as int? ?? 0,
        );
      }).toList();

      return Result.success(list);
    } catch (e) {
      return Result.failure(AppDatabaseException('Erro ao carregar previsão por cidade: $e'));
    }
  }

  /// Buscar previsão por cidade e por intervalo de datas
  Future<Result<List<Map<String, dynamic>>>> getForecastByCityAndDateRange(
    String cityName,
    String startDate,
    String endDate,
  ) async {
    try {
      final db = await database;
      final results = await db.rawQuery('''
        SELECT f.* FROM forecast_days f
        INNER JOIN cities c ON c.id = f.city_id
        WHERE c.name = ? AND f.date >= ? AND f.date <= ?
        ORDER BY f.date ASC
      ''', [cityName, startDate, endDate]);

      return Result.success(results);
    } catch (e) {
      return Result.failure(AppDatabaseException('Erro ao consultar previsão por intervalo: $e'));
    }
  }

  /// Retorna as previsões salvas offline no banco para a lista de cidades
  Future<Result<List<WeatherForecastModel>>> getCachedCitiesWeather() async {
    try {
      final db = await database;
      final cities = await db.query('cities', orderBy: 'updated_at DESC');

      final List<WeatherForecastModel> list = [];

      for (final c in cities) {
        final cityId = c['id'] as int;
        final forecastResult = await getForecast(cityId, days: 7);
        final forecastModels = forecastResult.dataOrNull ?? [];

        list.add(
          WeatherForecastModel(
            temp: c['temp'] as int? ?? 0,
            date: c['date'] as String? ?? '',
            time: '',
            conditionCode: '',
            description: c['description'] as String? ?? '',
            currently: 'offline',
            city: c['country'] as String? ?? '',
            imgId: '1',
            humidity: c['humidity'] as int? ?? 0,
            cloudiness: 0.0,
            rain: 0.0,
            windSpeedy: '',
            windDirection: 0,
            windCardinal: '',
            sunrise: '',
            sunset: '',
            moonPhase: 'full',
            conditionSlug: c['condition_slug'] as String? ?? 'cloud',
            cityName: c['name'] as String? ?? '',
            timezone: '',
            forecast: forecastModels,
          ),
        );
      }

      return Result.success(list);
    } catch (e) {
      return Result.failure(AppDatabaseException('Erro ao buscar dados offline: $e'));
    }
  }

  /// Limpar previsões antigas (mais antigas do que `daysToKeep` dias)
  Future<Result<int>> cleanOldForecasts({int daysToKeep = 7}) async {
    try {
      final db = await database;
      final cutoffDate = DateTime.now()
          .subtract(Duration(days: daysToKeep))
          .toIso8601String()
          .split('T')[0];

      final deletedRows = await db.delete(
        'forecast_days',
        where: 'date < ?',
        whereArgs: [cutoffDate],
      );

      debugPrint('Previsões antigas removidas: $deletedRows');
      return Result.success(deletedRows);
    } catch (e) {
      return Result.failure(AppDatabaseException('Erro ao limpar previsões antigas: $e'));
    }
  }
}
