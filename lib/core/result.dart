sealed class Result<S, E extends Exception> {
  const Result();

  R when<R>({
    required R Function(S success) success,
    required R Function(E exception, String? message) failure,
  }) {
    if (this is Success<S, E>) {
      return success((this as Success<S, E>).value);
    } else if (this is Failure<S, E>) {
      final failureResult = this as Failure<S, E>;
      return failure(failureResult.exception, failureResult.message);
    }
    throw Exception('Unknown Result type');
  }
}

final class Success<S, E extends Exception> extends Result<S, E> {
  const Success(this.value);
  final S value;
}

final class Failure<S, E extends Exception> extends Result<S, E> {
  const Failure(this.exception, {this.message});
  final E exception;
  final String? message;
}
