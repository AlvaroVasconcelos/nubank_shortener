import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/link_shortener/data/datasources/link_shortener_local_data_source.dart';
import '../features/link_shortener/data/datasources/link_shortener_remote_data_source.dart';
import '../features/link_shortener/data/repositories/link_shortener_repository_impl.dart';
import '../features/link_shortener/domain/repositories/link_shortener_repository.dart';
import '../features/link_shortener/domain/usecases/create_alias.dart';
import '../features/link_shortener/domain/usecases/get_history.dart';
import 'logger.dart';

final GetIt sl = GetIt.instance;

void resetServiceLocator() {
  sl.reset();
}

Future<void> init() async {
  final sharedPreferences = await SharedPreferences.getInstance();

  sl
    ..registerLazySingleton(() => CreateAlias(sl()))
    ..registerLazySingleton(() => GetHistory(sl()))
    ..registerLazySingleton<LinkShortenerRepository>(
      () => LinkShortenerRepositoryImpl(
        remoteDataSource: sl(),
        localDataSource: sl(),
      ),
    )
    ..registerLazySingleton<LinkShortenerRemoteDataSource>(
      () => LinkShortenerRemoteDataSourceImpl(sl()),
    )
    ..registerLazySingleton<LinkShortenerLocalDataSource>(
      () => LinkShortenerLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton(() => sharedPreferences)
    ..registerLazySingleton(http.Client.new)
    ..registerSingleton(() => AppLogger(Logger()));
}
