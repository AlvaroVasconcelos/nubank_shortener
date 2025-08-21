import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/l10n.dart';
import '../../domain/entities/url_alias.dart';

class ShortenedUrlTile extends StatelessWidget {
  const ShortenedUrlTile({required this.urlAlias, super.key});

  final UrlAlias urlAlias;

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: urlAlias.shortUrl));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.l10n.linkCopiedMessage(urlAlias.shortUrl),
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            child: ListTile(
              title: Text(
                urlAlias.shortUrl,
                key: const Key('shortUrlText'),
              ),
              subtitle: Text(
                urlAlias.originalUrl,
                key: const Key('originalUrlText'),
              ),
            ),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}
