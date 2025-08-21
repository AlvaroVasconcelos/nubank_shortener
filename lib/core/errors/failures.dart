abstract class Failure {
  const Failure({this.message});
  final String? message;
}

class DomainFailure extends Failure {
  const DomainFailure({super.message});
}

class ServerFailure extends Failure {
  const ServerFailure({super.message});
}

class CacheFailure extends Failure {
  const CacheFailure({super.message});
}
