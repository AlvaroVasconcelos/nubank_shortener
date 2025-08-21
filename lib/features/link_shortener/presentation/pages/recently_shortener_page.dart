import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../l10n/l10n.dart';

import '../bloc/link_shortener_bloc.dart';
import '../widgets/shortened_url_list.dart';

class RecentlyShortenerPage extends StatelessWidget {
  const RecentlyShortenerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Column(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                context.l10n.recentlyShortenedUrlsTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: BlocBuilder<LinkShortenerBloc, LinkShortenerState>(
              builder: (context, state) {
                return switch (state) {
                  LinkShortenerInitial() => const ShortenedUrlList(
                    history: [],
                  ),
                  LinkShortenerLoading() => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  LinkShortenerLoaded(history: final history) =>
                    ShortenedUrlList(history: history),
                  LinkShortenerError(history: final history) =>
                    ShortenedUrlList(history: history),
                  _ => const SizedBox.shrink(),
                };
              },
            ),
          ),
        ],
      ),
    );
  }
}
