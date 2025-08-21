import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nubank_shortener/app/app.dart';
import 'package:nubank_shortener/core/result.dart';
import 'package:nubank_shortener/core/service_locator.dart' as di;
import 'package:nubank_shortener/features/link_shortener/domain/entities/url_alias.dart';
import 'package:nubank_shortener/features/link_shortener/domain/repositories/link_shortener_repository.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/pages/recently_shortener_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'link_shortener_helper.dart';

class MockLinkShortenerRepository extends Mock
    implements LinkShortenerRepository {}

void main() {
  group('Mocked LinkShortener integration tests', () {
    late LinkShortenerHelper page;
    late MockLinkShortenerRepository mockRepository;

    const tOriginalUrl = 'https://www.example.com';
    const tShortenedUrl =
        'https://url-shortener-server.onrender.com/api/alias/629797257';

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
      await di.init();
      mockRepository = MockLinkShortenerRepository();

      if (di.sl.isRegistered<LinkShortenerRepository>()) {
        di.sl.unregister<LinkShortenerRepository>();
      }

      when(() => mockRepository.createAlias(any())).thenAnswer(
        (_) async => const Success(
          UrlAlias(
            alias: tShortenedUrl,
            originalUrl: tOriginalUrl,
            shortUrl: tShortenedUrl,
          ),
        ),
      );

      when(() => mockRepository.getHistory()).thenAnswer(
        (_) async => const Success([
          UrlAlias(
            alias: tShortenedUrl,
            originalUrl: tOriginalUrl,
            shortUrl: tShortenedUrl,
          ),
        ]),
      );

      di.sl.registerSingleton<LinkShortenerRepository>(mockRepository);
    });

    testWidgets(
      'should shorten a URL and display it in the history',
      (tester) async {
        page = LinkShortenerHelper(tester);
        await tester.pumpWidget(const App());
        await tester.pumpAndSettle();

        await page.enterUrl(tOriginalUrl);
        await page.tapShortenButton();

        expect(page.findOriginalUrlInList(tOriginalUrl), findsOneWidget);
        expect(page.findShortenedUrlInList(tShortenedUrl), findsOneWidget);
      },
    );
    testWidgets('should navigate to the recently shortened URLs page', (
      tester,
    ) async {
      page = LinkShortenerHelper(tester);
      await tester.pumpWidget(const App());
      await tester.pumpAndSettle();

      await page.tapRecentlyShortenedUrlsButton();

      expect(find.byType(RecentlyShortenerPage), findsOneWidget);
    });
  });
}
