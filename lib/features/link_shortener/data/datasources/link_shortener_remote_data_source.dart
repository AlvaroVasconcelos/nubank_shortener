import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/errors/exceptions.dart';
import '../models/url_alias_model.dart';

abstract class LinkShortenerRemoteDataSource {
  Future<UrlAliasModel> createAlias(String url);
}

class LinkShortenerRemoteDataSourceImpl
    implements LinkShortenerRemoteDataSource {
  LinkShortenerRemoteDataSourceImpl(this.client);

  final http.Client client;

  @override
  Future<UrlAliasModel> createAlias(String url) async {
    final response = await client.post(
      Uri.parse(
        'https://url-shortener-server.onrender.com/api/alias',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'url': url}),
    );

    if (response.statusCode != 200) {
      throw ServerException(message: 'Failed to create alias');
    }
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return UrlAliasModel.fromJson(responseBody);
  }
}
