import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nubank_shortener/core/result.dart';
import 'package:nubank_shortener/features/link_shortener/domain/entities/url_alias.dart';
import 'package:nubank_shortener/features/link_shortener/domain/repositories/link_shortener_repository.dart';
import 'package:nubank_shortener/features/link_shortener/domain/usecases/create_alias.dart';

class MockLinkShortenerRepository extends Mock
    implements LinkShortenerRepository {}

void main() {
  late CreateAlias usecase;
  late MockLinkShortenerRepository mockLinkShortenerRepository;

  setUp(() {
    mockLinkShortenerRepository = MockLinkShortenerRepository();
    usecase = CreateAlias(mockLinkShortenerRepository);
  });

  const tUrl = 'https://example.com';
  const tUrlAlias = UrlAlias(
    alias: '629797257',
    originalUrl: 'https://example.com',
    shortUrl: 'https://url-shortener-server.onrender.com/api/alias',
  );

  test('should create alias for the url from the repository', () async {
    when(
      () => mockLinkShortenerRepository.createAlias(any()),
    ).thenAnswer((_) async => const Success(tUrlAlias));
    final result = await usecase(tUrl);

    expect(result, const Success(tUrlAlias));
    verify(() => mockLinkShortenerRepository.createAlias(tUrl)).called(1);
    verifyNoMoreInteractions(mockLinkShortenerRepository);
  });
}
