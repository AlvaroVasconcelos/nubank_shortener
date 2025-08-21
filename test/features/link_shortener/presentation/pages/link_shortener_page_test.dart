import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nubank_shortener/features/link_shortener/domain/entities/url_alias.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/bloc/link_shortener_bloc.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/pages/link_shortener_page.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/widgets/shorten_url_input_field.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/widgets/shortened_url_list.dart';
import '../../../../helpers/helpers.dart';

class MockLinkShortenerBloc extends Mock implements LinkShortenerBloc {}

class FakeLinkShortenerEvent extends Fake implements LinkShortenerEvent {}

void main() {
  late MockLinkShortenerBloc mockLinkShortenerBloc;

  setUpAll(() {
    registerFallbackValue(FakeLinkShortenerEvent());
  });

  setUp(() {
    mockLinkShortenerBloc = MockLinkShortenerBloc();
    when(() => mockLinkShortenerBloc.close()).thenAnswer((_) async {});
  });

  const tUrlAlias = UrlAlias(
    alias: 'abc123',
    originalUrl: 'https://example.com',
    shortUrl: 'https://short.ly/abc123',
  );
  final tUrlAliasList = <UrlAlias>[tUrlAlias];

  const tUrl = 'https://example.com';

  group('LinkShortenerView', () {
    testWidgets('renders ShortenUrlInputField and ShortenedUrlList', (
      tester,
    ) async {
      when(
        () => mockLinkShortenerBloc.state,
      ).thenReturn(const LinkShortenerLoaded(history: []));
      when(
        () => mockLinkShortenerBloc.stream,
      ).thenAnswer((_) => const Stream.empty());

      await tester.pumpApp(
        BlocProvider<LinkShortenerBloc>(
          create: (context) => mockLinkShortenerBloc,
          child: const LinkShortenerPage(),
        ),
      );

      expect(find.byType(ShortenUrlInputField), findsOneWidget);
      expect(find.byType(ShortenedUrlList), findsOneWidget);
    });

    testWidgets('displays CircularProgressIndicator when loading', (
      tester,
    ) async {
      when(
        () => mockLinkShortenerBloc.state,
      ).thenReturn(LinkShortenerLoading());
      when(
        () => mockLinkShortenerBloc.stream,
      ).thenAnswer((_) => Stream.fromIterable([LinkShortenerLoading()]));

      await tester.pumpApp(
        BlocProvider<LinkShortenerBloc>(
          create: (context) => mockLinkShortenerBloc,
          child: const LinkShortenerPage(),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('displays SnackBar with error message when error state', (
      WidgetTester tester,
    ) async {
      const errorMessage = 'Failed to create alias';
      when(
        () => mockLinkShortenerBloc.state,
      ).thenReturn(const LinkShortenerError(errorMessage));
      when(() => mockLinkShortenerBloc.stream).thenAnswer(
        (_) => Stream.fromIterable([const LinkShortenerError(errorMessage)]),
      );

      await tester.pumpApp(
        BlocProvider<LinkShortenerBloc>(
          create: (context) => mockLinkShortenerBloc,
          child: const LinkShortenerPage(),
        ),
      );
      await tester.pump();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
    });

    testWidgets('adds CreateAliasEvent when Shorten button is pressed', (
      tester,
    ) async {
      when(
        () => mockLinkShortenerBloc.state,
      ).thenReturn(const LinkShortenerLoaded(history: []));
      when(
        () => mockLinkShortenerBloc.stream,
      ).thenAnswer((_) => const Stream.empty());
      when(() => mockLinkShortenerBloc.add(any())).thenReturn(null);

      await tester.pumpApp(
        BlocProvider<LinkShortenerBloc>(
          create: (context) => mockLinkShortenerBloc,
          child: const LinkShortenerPage(),
        ),
      );

      final textField = find.byType(TextField);
      await tester.enterText(textField, tUrl);
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();

      verify(
        () => mockLinkShortenerBloc.add(const CreateAliasEvent(tUrl)),
      ).called(1);
    });

    testWidgets('displays history when loaded state', (tester) async {
      when(
        () => mockLinkShortenerBloc.state,
      ).thenReturn(LinkShortenerLoaded(history: tUrlAliasList));
      when(() => mockLinkShortenerBloc.stream).thenAnswer(
        (_) =>
            Stream.fromIterable([LinkShortenerLoaded(history: tUrlAliasList)]),
      );

      await tester.pumpApp(
        BlocProvider<LinkShortenerBloc>(
          create: (context) => mockLinkShortenerBloc,
          child: const LinkShortenerPage(),
        ),
      );
      await tester.pump();

      expect(find.text(tUrlAlias.shortUrl), findsOneWidget);
      expect(find.text(tUrlAlias.originalUrl), findsOneWidget);
    });
  });
}
