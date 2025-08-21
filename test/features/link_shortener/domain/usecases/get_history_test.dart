import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nubank_shortener/core/result.dart';
import 'package:nubank_shortener/features/link_shortener/domain/entities/url_alias.dart';
import 'package:nubank_shortener/features/link_shortener/domain/repositories/link_shortener_repository.dart';
import 'package:nubank_shortener/features/link_shortener/domain/usecases/get_history.dart';

class MockLinkShortenerRepository extends Mock
    implements LinkShortenerRepository {}

void main() {
  late GetHistory usecase;
  late MockLinkShortenerRepository mockLinkShortenerRepository;

  setUp(() {
    mockLinkShortenerRepository = MockLinkShortenerRepository();
    usecase = GetHistory(mockLinkShortenerRepository);
  });

  const tUrlAlias = UrlAlias(
    alias: '629797257',
    originalUrl: 'https://example.com',
    shortUrl: 'https://url-shortener-server.onrender.com/api/alias',
  );
  final tUrlAliasList = <UrlAlias>[tUrlAlias];

  test('should get history of urls from the repository', () async {
    when(
      () => mockLinkShortenerRepository.getHistory(),
    ).thenAnswer((_) async => Success(tUrlAliasList));

    final result = await usecase();

    expect((result as Success).value, equals(tUrlAliasList));
    verify(() => mockLinkShortenerRepository.getHistory()).called(1);
    verifyNoMoreInteractions(mockLinkShortenerRepository);
  });
}
