import 'dart:async';

import '../../../../core/result.dart';
import '../entities/url_alias.dart';
import '../repositories/link_shortener_repository.dart';

class CreateAlias {
  CreateAlias(this.repository);

  final LinkShortenerRepository repository;

  FutureOr<Result<UrlAlias, Exception>> call(String url) {
    return repository.createAlias(url);
  }
}
