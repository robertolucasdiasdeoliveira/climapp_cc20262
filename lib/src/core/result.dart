/// Padrão Result Pattern utilizando Sealed Classes (Dart 3+)
/// Garante acoplamento seguro e eliminação de exceções não tratadas na UI/Controllers.
sealed class Result<T> {
  const Result();

  factory Result.success(T data) = Success<T>;
  factory Result.failure(Exception exception, [String? message]) = Failure<T>;

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? get dataOrNull => switch (this) {
        Success(data: final d) => d,
        Failure() => null,
      };

  Exception? get exceptionOrNull => switch (this) {
        Success() => null,
        Failure(exception: final e) => e,
      };

  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(Exception exception, String message) onFailure,
  }) {
    return switch (this) {
      Success(data: final d) => onSuccess(d),
      Failure(exception: final e, message: final m) => onFailure(e, m),
    };
  }
}

final class Success<T> extends Result<T> {
  final T data;
  const Success(this.data);
}

final class Failure<T> extends Result<T> {
  final Exception exception;
  final String message;

  Failure(this.exception, [String? message])
      : message = message ?? exception.toString();
}
