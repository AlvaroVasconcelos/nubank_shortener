import 'package:equatable/equatable.dart';

class UrlAlias extends Equatable {
  const UrlAlias({
    required this.alias,
    required this.originalUrl,
    required this.shortUrl,
  });

  final String alias;
  final String originalUrl;
  final String shortUrl;

  @override
  List<Object?> get props => [alias, originalUrl, shortUrl];
}
