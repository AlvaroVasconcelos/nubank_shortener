import '../../domain/entities/url_alias.dart';

class UrlAliasModel extends UrlAlias {
  const UrlAliasModel({
    required super.alias,
    required super.originalUrl,
    required super.shortUrl,
  });

  factory UrlAliasModel.fromJson(Map<String, dynamic> json) {
    return UrlAliasModel(
      alias: json['alias'] as String,
      originalUrl: (json['_links'] as Map<String, dynamic>)['self'] as String,
      shortUrl: (json['_links'] as Map<String, dynamic>)['short'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'alias': alias,
    '_links': {
      'self': originalUrl,
      'short': shortUrl,
    },
  };

  UrlAlias toEntity() => this;
}
