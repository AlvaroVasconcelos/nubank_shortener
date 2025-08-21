import 'package:flutter/material.dart';

import '../../domain/entities/url_alias.dart';
import 'shortened_url_tile.dart';

class ShortenedUrlList extends StatelessWidget {
  const ShortenedUrlList({
    required this.history,
    super.key,
  });

  final List<UrlAlias> history;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      key: const Key('shortenedUrlList'),
      itemCount: history.length,
      itemBuilder: (context, index) {
        final urlAlias = history[index];
        return ShortenedUrlTile(urlAlias: urlAlias);
      },
    );
  }
}
