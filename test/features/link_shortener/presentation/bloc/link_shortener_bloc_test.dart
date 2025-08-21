import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nubank_shortener/core/errors/exceptions.dart';
import 'package:nubank_shortener/core/result.dart';
import 'package:nubank_shortener/core/service_locator.dart' as di;
import 'package:nubank_shortener/features/link_shortener/domain/entities/url_alias.dart';
import 'package:nubank_shortener/features/link_shortener/domain/usecases/create_alias.dart';
import 'package:nubank_shortener/features/link_shortener/domain/usecases/get_history.dart';
import 'package:nubank_shortener/features/link_shortener/presentation/bloc/link_shortener_bloc.dart';
import 'package:nubank_shortener/l10n/gen/app_localizations_en.dart';

import '../../../../helpers/helpers.dart';

class MockCreateAlias extends Mock implements CreateAlias {}

class MockGetHistory extends Mock implements GetHistory {}

void main() {
  late LinkShortenerBloc linkShortenerBloc;
  late MockCreateAlias mockCreateAlias;
  late MockGetHistory mockGetHistory;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    resetServiceLocator();
    setupSharedPreferencesMocks();
    await di.init();
    mockCreateAlias = MockCreateAlias();
    mockGetHistory = MockGetHistory();
    linkShortenerBloc = LinkShortenerBloc(
      createAlias: mockCreateAlias,
      getHistory: mockGetHistory,
      l10n: AppLocalizationsEn(),
    );
  });

  tearDown(() {
    linkShortenerBloc.close();
  });

  const tUrl = 'https://example.com';
  const tUrlAlias = UrlAlias(
    alias: '629797257',
    originalUrl: 'https://example.com',
    shortUrl: 'https://url-shortener-server.onrender.com/api/alias',
  );

  final tUrlAliasList = <UrlAlias>[tUrlAlias];

  group('LinkShortenerBloc', () {
    test('initial state should be LinkShortenerInitial', () {
      expect(linkShortenerBloc.state, LinkShortenerInitial());
    });

    blocTest<LinkShortenerBloc, LinkShortenerState>(
      'should emit [LinkShortenerLoading, LinkShortenerLoaded] when '
      'CreateAliasEvent is added and succeeds',
      build: () {
        when(() => mockCreateAlias(any())).thenAnswer(
          (_) async => const Success(tUrlAlias),
        );
        when(() => mockGetHistory()).thenAnswer(
          (_) async => Success(tUrlAliasList),
        );
        return linkShortenerBloc;
      },
      act: (bloc) => bloc.add(const CreateAliasEvent(tUrl)),
      expect: () => <LinkShortenerState>[
        LinkShortenerLoading(),
        const LinkShortenerLoaded(history: [tUrlAlias]),
      ],
      verify: (_) {
        verify(() => mockCreateAlias(tUrl)).called(1);
        verify(() => mockGetHistory()).called(1);
      },
    );

    blocTest<LinkShortenerBloc, LinkShortenerState>(
      'should emit [LinkShortenerLoading, LinkShortenerError] when '
      'CreateAliasEvent is added and fails',
      build: () {
        when(
          () => mockCreateAlias(any()),
        ).thenAnswer(
          (_) async =>
              Failure(ServerException(), message: 'Failed to create alias'),
        );
        return linkShortenerBloc;
      },

      act: (bloc) => bloc.add(const CreateAliasEvent(tUrl)),
      expect: () => <LinkShortenerState>[
        LinkShortenerLoading(),
        const LinkShortenerError('Failed to create alias'),
      ],
      verify: (_) {
        verify(() => mockCreateAlias(tUrl)).called(1);
      },
    );

    blocTest<LinkShortenerBloc, LinkShortenerState>(
      'should emit [LinkShortenerLoading, LinkShortenerLoaded] when '
      'GetHistoryEvent is added and succeeds',
      build: () {
        when(() => mockGetHistory()).thenAnswer(
          (_) async => Success(tUrlAliasList),
        );
        return linkShortenerBloc;
      },
      act: (bloc) => bloc.add(GetHistoryEvent()),
      expect: () => <LinkShortenerState>[
        LinkShortenerLoading(),
        LinkShortenerLoaded(history: tUrlAliasList),
      ],
      verify: (_) {
        verify(() => mockGetHistory()).called(1);
      },
    );

    blocTest<LinkShortenerBloc, LinkShortenerState>(
      'should emit [LinkShortenerLoading, LinkShortenerError] when '
      'GetHistoryEvent is added and fails',
      build: () {
        when(
          () => mockGetHistory(),
        ).thenAnswer(
          (_) async =>
              Failure(CacheException(), message: 'Failed to get history'),
        );
        return linkShortenerBloc;
      },
      act: (bloc) => bloc.add(GetHistoryEvent()),
      expect: () => <LinkShortenerState>[
        LinkShortenerLoading(),
        const LinkShortenerError('Failed to get history'),
      ],
      verify: (_) {
        verify(() => mockGetHistory()).called(1);
      },
    );
  });
}
