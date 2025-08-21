import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nubank_shortener/core/service_locator.dart' as di;
import 'package:nubank_shortener/features/link_shortener/data/datasources/link_shortener_local_data_source.dart';
import 'package:nubank_shortener/features/link_shortener/data/models/url_alias_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/helpers.dart';

class MockSharedPreferences extends Mock implements SharedPreferences {}

void main() {
  late LinkShortenerLocalDataSourceImpl dataSource;
  late MockSharedPreferences mockSharedPreferences;

  setUp(() async {
    resetServiceLocator();
    setupSharedPreferencesMocks();
    await di.init();
    mockSharedPreferences = MockSharedPreferences();
    dataSource = LinkShortenerLocalDataSourceImpl(mockSharedPreferences);
  });

  group('cacheUrlAlias', () {
    const tUrlAliasModel = UrlAliasModel(
      alias: 'abc123',
      originalUrl: 'https://example.com',
      shortUrl: 'https://short.ly/abc123',
    );

    test('should cache the UrlAliasModel to SharedPreferences', () async {
      when(() => mockSharedPreferences.getStringList(any())).thenReturn(null);
      when(
        () => mockSharedPreferences.setStringList(any(), any()),
      ).thenAnswer((_) async => true);
      await dataSource.cacheUrlAlias(tUrlAliasModel);
      verify(
        () => mockSharedPreferences.setStringList(
          'history',
          [jsonEncode(tUrlAliasModel.toJson())],
        ),
      ).called(1);
    });

    test(
      'should add the new UrlAliasModel to the beginning of the history',
      () async {
        final existingHistory = [
          const UrlAliasModel(
            alias: 'def456',
            originalUrl: 'https://example2.com',
            shortUrl: 'https://short.ly/def456',
          ).toJson(),
        ];
        when(
          () => mockSharedPreferences.getStringList(any()),
        ).thenReturn(existingHistory.map(jsonEncode).toList());
        when(
          () => mockSharedPreferences.setStringList(any(), any()),
        ).thenAnswer((_) async => true);
        await dataSource.cacheUrlAlias(tUrlAliasModel);
        verify(
          () => mockSharedPreferences.setStringList(
            'history',
            [
              jsonEncode(tUrlAliasModel.toJson()),
              jsonEncode(existingHistory[0]),
            ],
          ),
        ).called(1);
      },
    );
  });

  group('getHistory', () {
    const tUrlAliasModel = UrlAliasModel(
      alias: 'abc123',
      originalUrl: 'https://example.com',
      shortUrl: 'https://short.ly/abc123',
    );

    test(
      'should return a list of UrlAliasModel from SharedPreferences',
      () async {
        final jsonStringList = [
          jsonEncode(tUrlAliasModel.toJson()),
        ];
        when(
          () => mockSharedPreferences.getStringList(any()),
        ).thenReturn(jsonStringList);
        final result = await dataSource.getHistory();
        expect(result, equals([tUrlAliasModel]));
      },
    );

    test('should return an empty list when no history is found', () async {
      when(() => mockSharedPreferences.getStringList(any())).thenReturn(null);
      final result = await dataSource.getHistory();
      expect(result, equals([]));
    });
  });
}
