import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/features/link_shortener/domain/entities/url_alias.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/widgets/shortened_url_tile.dart';

import '../../../../helpers/helpers.dart';

void main() {
  group('ShortenedUrlTile', () {
    const tUrlAlias = UrlAlias(
      alias: 'abc123',
      originalUrl: 'https://example.com',
      shortUrl: 'https://short.ly/abc123',
    );

    testWidgets('renders short and original URLs', (WidgetTester tester) async {
      await tester.pumpApp(
        const ShortenedUrlTile(urlAlias: tUrlAlias),
      );

      expect(find.text(tUrlAlias.shortUrl), findsOneWidget);
      expect(find.text(tUrlAlias.originalUrl), findsOneWidget);
    });

    testWidgets(
      'taps on tile copies short URL to clipboard and shows snackbar',
      (WidgetTester tester) async {
        await tester.pumpApp(
          const Scaffold(body: ShortenedUrlTile(urlAlias: tUrlAlias)),
        );

        TestWidgetsFlutterBinding.ensureInitialized();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              SystemChannels.platform,
              (MethodCall methodCall) async {
                if (methodCall.method == 'Clipboard.setData') {
                  expect(
                    (methodCall.arguments as Map<String, dynamic>)['text'],
                    tUrlAlias.shortUrl,
                  );
                }
                return null;
              },
            );

        await tester.tap(find.byType(ListTile));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsOneWidget);
        expect(
          find.text('Link copied: ${tUrlAlias.shortUrl}'),
          findsOneWidget,
        );
      },
    );
  });
}
