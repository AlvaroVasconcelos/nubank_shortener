import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/features/link_shortener/domain/entities/url_alias.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/widgets/shortened_url_list.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/widgets/shortened_url_tile.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  group('ShortenedUrlList', () {
    const tUrlAlias1 = UrlAlias(
      alias: 'abc123',
      originalUrl: 'https://example.com',
      shortUrl: 'https://short.ly/abc123',
    );
    const tUrlAlias2 = UrlAlias(
      alias: 'def456',
      originalUrl: 'https://example2.com',
      shortUrl: 'https://short.ly/def456',
    );
    final tHistory = [tUrlAlias1, tUrlAlias2];

    testWidgets('renders title and a list of ShortenedUrlTiles', (
      tester,
    ) async {
      await tester.pumpApp(
        ShortenedUrlList(history: tHistory),
      );

      expect(find.byType(ShortenedUrlTile), findsNWidgets(tHistory.length));
      expect(find.text(tUrlAlias1.shortUrl), findsOneWidget);
      expect(find.text(tUrlAlias2.shortUrl), findsOneWidget);
    });
  });
}
