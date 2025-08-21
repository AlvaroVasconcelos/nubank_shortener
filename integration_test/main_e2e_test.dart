import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/app/app.dart';
import 'package:nubank_shortener/core/service_locator.dart' as di;
import 'package:shared_preferences/shared_preferences.dart';

import 'link_shortener_helper.dart';

void main() {
  group('Link Shortener', () {
    late LinkShortenerHelper page;

    const tOriginalUrl = 'https://www.example.com';
    const tShortenedUrl =
        'https://url-shortener-server.onrender.com/api/alias/629797257';

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
      await di.init();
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
  });
}
