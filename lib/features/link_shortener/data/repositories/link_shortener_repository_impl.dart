import '../../../../core/errors/exceptions.dart';
import '../../../../core/result.dart';
import '../../domain/entities/url_alias.dart';
import '../../domain/repositories/link_shortener_repository.dart';
import '../datasources/link_shortener_local_data_source.dart';
import '../datasources/link_shortener_remote_data_source.dart';

class LinkShortenerRepositoryImpl implements LinkShortenerRepository {
  LinkShortenerRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  final LinkShortenerRemoteDataSource remoteDataSource;
  final LinkShortenerLocalDataSource localDataSource;

  @override
  Future<Result<UrlAlias, Exception>> createAlias(String url) async {
    try {
      final urlAliasModel = await remoteDataSource.createAlias(url);
      await localDataSource.cacheUrlAlias(urlAliasModel);
      return Success(urlAliasModel.toEntity());
    } on ServerException catch (e) {
      return Failure(e, message: e.message);
    } on CacheException catch (e) {
      return Failure(e, message: e.message);
    }
  }

  @override
  Future<Result<List<UrlAlias>, Exception>> getHistory() async {
    try {
      final history = await localDataSource.getHistory();
      final entities = history.map((e) => e.toEntity());
      return Success(entities.toList());
    } on CacheException catch (e) {
      return Failure(e, message: e.message);
    }
  }
}
