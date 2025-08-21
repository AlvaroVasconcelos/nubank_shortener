import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../l10n/l10n.dart';

import '../bloc/link_shortener_bloc.dart';
import '../widgets/shorten_url_button.dart';
import '../widgets/shorten_url_input_field.dart';
import '../widgets/shortened_url_list.dart';

class LinkShortenerPage extends StatefulWidget {
  const LinkShortenerPage({super.key});

  @override
  State<LinkShortenerPage> createState() => _LinkShortenerPageState();
}

class _LinkShortenerPageState extends State<LinkShortenerPage> {
  final _textController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return BlocListener<LinkShortenerBloc, LinkShortenerState>(
      listener: (context, state) {
        if (state is LinkShortenerError) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.message),
              ),
            );
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('URL Shortener')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ShortenUrlInputField(
                controller: _textController,
                onSubmitted: () {
                  context.read<LinkShortenerBloc>().add(
                    CreateAliasEvent(_textController.text),
                  );
                  _textController.clear();
                },
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    context.l10n.lastShortenedUrlsTitle,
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
              ShortenUrlButton(
                key: const Key('RecentlyShortenedUrlsButton'),
                title: 'Recently shortened Urls',

                onTap: () {
                  Navigator.pushNamed(context, '/recently');
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
