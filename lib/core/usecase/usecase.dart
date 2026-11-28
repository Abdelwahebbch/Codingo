/// A single application action. Each use case exposes one [call] method.
abstract interface class UseCase<T, Params> {
  Future<T> call(Params params);
}

/// Parameter type for use cases that take no input.
final class NoParams {
  const NoParams();
}
