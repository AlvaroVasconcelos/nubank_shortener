import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/errors/exceptions.dart';
import '../models/url_alias_model.dart';

abstract class LinkShortenerLocalDataSource {
  Future<void> cacheUrlAlias(UrlAliasModel urlAlias);
  Future<List<UrlAliasModel>> getHistory();
}

class LinkShortenerLocalDataSourceImpl implements LinkShortenerLocalDataSource {
  LinkShortenerLocalDataSourceImpl(this.sharedPreferences);

  final SharedPreferences sharedPreferences;

  static const _historyKey = 'history';

  @override
  Future<void> cacheUrlAlias(UrlAliasModel urlAlias) async {
    try {
      final history = await getHistory();
      history.insert(0, urlAlias);
      await sharedPreferences.setStringList(
        _historyKey,
        history.map((e) => jsonEncode(e.toJson())).toList(),
      );
    } on Exception {
      throw CacheException(message: 'Failed to cache URL alias');
    }
  }

  @override
  Future<List<UrlAliasModel>> getHistory() async {
    try {
      final history = sharedPreferences.getStringList(_historyKey) ?? [];

      final historyModels = history
          .map(
            (e) =>
                UrlAliasModel.fromJson(jsonDecode(e) as Map<String, dynamic>),
          )
          .toList();
      return historyModels;
    } on Exception {
      throw CacheException(message: 'Failed to get history');
    }
  }
}
