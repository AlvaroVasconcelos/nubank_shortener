import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class LinkShortenerHelper {
  const LinkShortenerHelper(this.tester);

  final WidgetTester tester;

  Finder get urlInputField => find.byKey(const Key('urlInputField'));
  Finder get shortenButton => find.byKey(const Key('shortenButton'));
  Finder get shortenedUrlList => find.byKey(const Key('shortenedUrlList'));
  Finder get circularProgressIndicator => find.byType(
    CircularProgressIndicator,
  );
  Finder get snackBar => find.byType(SnackBar);

  Future<void> enterUrl(String url) async {
    await tester.enterText(urlInputField, url);
    await tester.pumpAndSettle();
  }

  Future<void> tapShortenButton() async {
    await tester.tap(shortenButton);
    await tester.pumpAndSettle();
  }

  Finder findOriginalUrlInList(String url) {
    return find.descendant(
      of: shortenedUrlList,
      matching: find.text(url),
    );
  }

  Finder findShortenedUrlInList(String url) {
    return find.descendant(
      of: shortenedUrlList,
      matching: find.text(url),
    );
  }

  Finder findAliasInList(String alias) {
    return find.descendant(
      of: shortenedUrlList,
      matching: find.text(alias),
    );
  }

  Future<void> tapRecentlyShortenedUrlsButton() async {
    await tester.tap(find.byKey(const Key('RecentlyShortenedUrlsButton')));
    await tester.pumpAndSettle();
  }
}
