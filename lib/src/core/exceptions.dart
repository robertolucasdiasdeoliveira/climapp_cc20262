/// Exceções customizadas da aplicação (Result Pattern)
library;

class NetworkException implements Exception {
  final String message;
  const NetworkException([this.message = 'Falha de conexão com a rede.']);

  @override
  String toString() => message;
}

class ServerException implements Exception {
  final String message;
  final int? statusCode;
  const ServerException([this.message = 'Falha no servidor.', this.statusCode]);

  @override
  String toString() => message;
}

class AppDatabaseException implements Exception {
  final String message;
  const AppDatabaseException([this.message = 'Erro ao acessar o banco de dados local.']);

  @override
  String toString() => message;
}

class ParseException implements Exception {
  final String message;
  const ParseException([this.message = 'Erro no processamento dos dados.']);

  @override
  String toString() => message;
}

class SensorException implements Exception {
  final String message;
  const SensorException([this.message = 'Sensor indisponível ou permissão negada.']);

  @override
  String toString() => message;
}
