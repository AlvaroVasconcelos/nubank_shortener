import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nubank_shortener/core/errors/exceptions.dart';
import 'package:nubank_shortener/core/result.dart';
import 'package:nubank_shortener/core/service_locator.dart' as di;
import 'package:nubank_shortener/features/link_shortener/data/datasources/link_shortener_local_data_source.dart';
import 'package:nubank_shortener/features/link_shortener/data/datasources/link_shortener_remote_data_source.dart';
import 'package:nubank_shortener/features/link_shortener/data/models/url_alias_model.dart';
import 'package:nubank_shortener/features/link_shortener/data/repositories/link_shortener_repository_impl.dart';
import 'package:nubank_shortener/features/link_shortener/domain/entities/url_alias.dart';

import '../../../../helpers/helpers.dart';

class MockLinkShortenerRemoteDataSource extends Mock
    implements LinkShortenerRemoteDataSource {}

class MockLinkShortenerLocalDataSource extends Mock
    implements LinkShortenerLocalDataSourceImpl {}

void main() {
  late LinkShortenerRepositoryImpl repository;
  late MockLinkShortenerRemoteDataSource mockRemoteDataSource;
  late MockLinkShortenerLocalDataSource mockLocalDataSource;

  const tUrlAliasModel = UrlAliasModel(
    alias: '629797257',
    originalUrl: 'https://example.com',
    shortUrl: 'https://url-shortener-server.onrender.com/api/alias',
  );

  setUpAll(() {
    registerFallbackValue(tUrlAliasModel);
  });

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    resetServiceLocator();
    setupSharedPreferencesMocks();
    await di.init();
    mockRemoteDataSource = MockLinkShortenerRemoteDataSource();
    mockLocalDataSource = MockLinkShortenerLocalDataSource();
    repository = LinkShortenerRepositoryImpl(
      remoteDataSource: mockRemoteDataSource,
      localDataSource: mockLocalDataSource,
    );
  });

  group('createAlias', () {
    const tUrl = 'https://example.com';
    const UrlAlias tUrlAlias = tUrlAliasModel;

    test(
      'should return UrlAlias when the call to remote data source is '
      'successful',
      () async {
        when(
          () => mockRemoteDataSource.createAlias(any()),
        ).thenAnswer((_) async => tUrlAliasModel);
        when(
          () => mockLocalDataSource.cacheUrlAlias(any()),
        ).thenAnswer((_) async => Future.value());
        final result = await repository.createAlias(tUrl);
        verify(() => mockRemoteDataSource.createAlias(tUrl)).called(1);
        verify(
          () => mockLocalDataSource.cacheUrlAlias(tUrlAliasModel),
        ).called(1);
        expect((result as Success).value, equals(tUrlAlias));
      },
    );

    test(
      'should return ServerException when the call to remote data source is '
      'unsuccessful',
      () async {
        when(
          () => mockRemoteDataSource.createAlias(any()),
        ).thenThrow(ServerException(message: 'Failed to create alias'));
        final result = await repository.createAlias(tUrl);
        expect(result, isA<Failure<UrlAlias, Exception>>());
        expect((result as Failure).exception, isA<ServerException>());
        verify(() => mockRemoteDataSource.createAlias(tUrl)).called(1);
        verifyNoMoreInteractions(mockLocalDataSource);
      },
    );

    test(
      'should return CacheException when caching to local data source fails',
      () async {
        when(
          () => mockRemoteDataSource.createAlias(any()),
        ).thenAnswer((_) async => tUrlAliasModel);
        when(
          () => mockLocalDataSource.cacheUrlAlias(any()),
        ).thenThrow(CacheException(message: 'Failed to cache alias'));
        final result = await repository.createAlias(tUrl);
        expect(result, isA<Failure<UrlAlias, Exception>>());
        expect((result as Failure).exception, isA<CacheException>());
        verify(() => mockRemoteDataSource.createAlias(tUrl)).called(1);
        verify(
          () => mockLocalDataSource.cacheUrlAlias(tUrlAliasModel),
        ).called(1);
      },
    );
  });

  group('getHistory', () {
    final tUrlAliasList = <UrlAliasModel>[tUrlAliasModel];

    test(
      'should return list of UrlAlias from local data source',
      () async {
        when(
          () => mockLocalDataSource.getHistory(),
        ).thenAnswer((_) async => tUrlAliasList);
        final result = await repository.getHistory();
        expect(
          (result as Success).value,
          equals(tUrlAliasList.map((e) => e.toEntity()).toList()),
        );
        verify(() => mockLocalDataSource.getHistory()).called(1);
      },
    );

    test(
      '''
should return CacheException when getting history from local data source fails''',
      () async {
        when(
          () => mockLocalDataSource.getHistory(),
        ).thenThrow(CacheException(message: 'Failed to get history'));
        final result = await repository.getHistory();
        expect(result, isA<Failure<List<UrlAlias>, Exception>>());
        expect((result as Failure).exception, isA<CacheException>());
        verify(() => mockLocalDataSource.getHistory()).called(1);
      },
    );
  });
}
