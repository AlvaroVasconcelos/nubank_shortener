import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:nubank_shortener/features/link_shortener/data/datasources/link_shortener_remote_data_source.dart';
import 'package:nubank_shortener/features/link_shortener/data/models/url_alias_model.dart';

import '../../../../helpers/helpers.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late LinkShortenerRemoteDataSource dataSource;
  late MockHttpClient mockHttpClient;

  setUpAll(() {
    registerFallbackValue(Uri.parse(''));
  });

  setUp(() async {
    resetServiceLocator();
    setupSharedPreferencesMocks();
    mockHttpClient = MockHttpClient();
    dataSource = LinkShortenerRemoteDataSourceImpl(mockHttpClient);
  });

  group('createAlias', () {
    const tUrl = 'https://example.com';
    const tUrlAliasModel = UrlAliasModel(
      alias: 'abc123',
      originalUrl: 'https://example.com',
      shortUrl: 'https://short.ly/abc123',
    );

    test(
      'should return UrlAliasModel when the response code is 200 (success)',
      () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({
              'alias': 'abc123',
              '_links': {
                'self': 'https://example.com',
                'short': 'https://short.ly/abc123',
              },
            }),
            200,
          ),
        );
        final result = await dataSource.createAlias(tUrl);
        expect(result, equals(tUrlAliasModel));
      },
    );

    test(
      'should throw a ServerException when the response code is 404 or other',
      () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer(
          (_) async => http.Response('Something went wrong', 404),
        );
        final call = dataSource.createAlias(tUrl);
        expect(() => call, throwsA(const TypeMatcher<Exception>()));
      },
    );
  });
}
