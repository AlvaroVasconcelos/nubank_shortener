@Tags(['smoke'])
library;

import 'dart:io';

import 'package:essense_llama/essense_llama.dart';
import 'package:test/test.dart';

/// Opt-in end-to-end smoke test of the native stack: GGUF load →
/// tokenize → decode → sample → FFI → worker isolate → UTF-8 stream.
///
/// Skipped unless both environment variables point at real files:
///
/// ```sh
/// ESSENSE_SMOKE_MODEL=/path/model.gguf \
/// ESSENSE_SMOKE_LIB=/path/libessense_llama.so \
/// dart test
/// ```
///
/// Any GGUF works — including a tiny random-weight model — because the
/// assertions cover mechanics, not output quality.
void main() {
  final modelPath = Platform.environment['ESSENSE_SMOKE_MODEL'];
  final libraryPath = Platform.environment['ESSENSE_SMOKE_LIB'];
  final configured =
      modelPath != null &&
      libraryPath != null &&
      File(modelPath).existsSync() &&
      File(libraryPath).existsSync();

  test(
    'LlamaSession generates through the real native stack',
    () async {
      final session = LlamaSession(
        LlamaConfig(
          modelPath: modelPath!,
          libraryPath: libraryPath,
          contextSize: 512,
        ),
      );

      await session.load();
      expect(session.isLoaded, isTrue);

      const params = LlamaSamplingParams(maxTokens: 16, seed: 7);
      final first = await session
          .generate('Olá, mundo!', params: params)
          .toList();
      expect(first, isNotEmpty, reason: 'no pieces were streamed');

      // A second generation must work on the same handle.
      final second = await session
          .generate('De novo:', params: params)
          .toList();
      expect(second, isNotEmpty);

      await session.dispose();
      expect(session.isLoaded, isFalse);
    },
    skip: configured
        ? false
        : 'set ESSENSE_SMOKE_MODEL and ESSENSE_SMOKE_LIB to run',
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'load fails cleanly for a missing model',
    () async {
      final session = LlamaSession(
        LlamaConfig(
          modelPath: '/nonexistent/model.gguf',
          libraryPath: libraryPath,
        ),
      );
      await expectLater(session.load(), throwsA(isA<LlamaException>()));
    },
    skip: configured ? false : 'set ESSENSE_SMOKE_LIB to run',
  );

  test('generate before load throws', () {
    final session = LlamaSession(
      const LlamaConfig(modelPath: 'whatever.gguf'),
    );
    expect(
      () => session.generate('oi'),
      throwsA(isA<LlamaException>()),
    );
  });
}
