import '../../../../core/result.dart';
import '../entities/url_alias.dart';

abstract class LinkShortenerRepository {
  Future<Result<UrlAlias, Exception>> createAlias(String url);
  Future<Result<List<UrlAlias>, Exception>> getHistory();
}
