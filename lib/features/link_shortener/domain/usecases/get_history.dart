import 'dart:async';

import '../../../../core/result.dart';
import '../entities/url_alias.dart';
import '../repositories/link_shortener_repository.dart';

class GetHistory {
  GetHistory(this.repository);

  final LinkShortenerRepository repository;

  FutureOr<Result<List<UrlAlias>, Exception>> call() {
    return repository.getHistory();
  }
}
