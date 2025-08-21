import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/features/link_shortener/data/models/url_alias_model.dart';
import 'package:nubank_shortener/features/link_shortener/domain/entities/url_alias.dart';

void main() {
  const tUrlAliasModel = UrlAliasModel(
    alias: '629797257',
    originalUrl: 'https://example.com',
    shortUrl: 'https://url-shortener-server.onrender.com/api/alias',
  );

  test('should be a subclass of UrlAlias entity', () {
    expect(tUrlAliasModel, isA<UrlAlias>());
  });

  group('fromJson', () {
    test('should return a valid model when the JSON is valid', () {
      final jsonMap = {
        'alias': '629797257',
        '_links': {
          'self': 'https://example.com',
          'short': 'https://url-shortener-server.onrender.com/api/alias',
        },
      };

      final result = UrlAliasModel.fromJson(jsonMap);
      expect(result, tUrlAliasModel);
    });
  });

  group('toJson', () {
    test('should return a JSON map containing the proper data', () {
      final result = tUrlAliasModel.toJson();
      final expectedJsonMap = {
        'alias': '629797257',
        '_links': {
          'self': 'https://example.com',
          'short': 'https://url-shortener-server.onrender.com/api/alias',
        },
      };
      expect(result, expectedJsonMap);
    });
  });
}
