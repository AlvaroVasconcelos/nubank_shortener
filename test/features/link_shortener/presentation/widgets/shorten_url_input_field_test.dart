import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/widgets/shorten_url_input_field.dart';

import '../../../../helpers/helpers.dart';

void main() {
  group('ShortenUrlInputField', () {
    testWidgets('renders TextField and IconButton', (
      WidgetTester tester,
    ) async {
      final controller = TextEditingController();
      await tester.pumpApp(
        ShortenUrlInputField(
          controller: controller,
          onSubmitted: () {},
        ),
      );

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(IconButton), findsOneWidget);
      expect(find.text('http://sou.nu'), findsOneWidget);
    });

    testWidgets('calls onSubmitted when IconButton is tapped', (
      WidgetTester tester,
    ) async {
      final controller = TextEditingController();
      var submitted = false;
      await tester.pumpApp(
        ShortenUrlInputField(
          controller: controller,
          onSubmitted: () {
            submitted = true;
          },
        ),
      );

      await tester.tap(find.byType(IconButton));
      expect(submitted, isTrue);
    });

    testWidgets('calls onSubmitted when text is submitted', (
      WidgetTester tester,
    ) async {
      final controller = TextEditingController();
      var submitted = false;
      await tester.pumpApp(
        ShortenUrlInputField(
          controller: controller,
          onSubmitted: () {
            submitted = true;
          },
        ),
      );

      await tester.enterText(find.byType(TextField), 'test.com');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(submitted, isTrue);
    });
  });
}
