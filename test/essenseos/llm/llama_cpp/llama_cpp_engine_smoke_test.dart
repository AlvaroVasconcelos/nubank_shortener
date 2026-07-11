@Tags(['smoke'])
library;

import 'dart:io';

import 'package:essense_llama/essense_llama.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/llm/llama_cpp/llama_cpp_engine.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';

/// Opt-in end-to-end smoke test of the native pipeline: GGUF load →
/// tokenize → decode → sample → FFI → worker isolate → UTF-8 stream.
///
/// Skipped unless both environment variables point at real files:
///
/// ```sh
/// ESSENSE_SMOKE_MODEL=/path/model.gguf \
/// ESSENSE_SMOKE_LIB=/path/libessense_llama.so \
/// flutter test test/essenseos/llm/llama_cpp --tags smoke
/// ```
///
/// Any GGUF works — including a tiny random-weight model — because the
/// assertions cover mechanics (streaming, termination, reuse), not
/// output quality.
void main() {
  final modelPath = Platform.environment['ESSENSE_SMOKE_MODEL'];
  final libraryPath = Platform.environment['ESSENSE_SMOKE_LIB'];
  final configured =
      modelPath != null &&
      libraryPath != null &&
      File(modelPath).existsSync() &&
      File(libraryPath).existsSync();

  test(
    'LlamaCppEngine generates through the real native stack',
    () async {
      final engine = LlamaCppEngine(
        config: LlamaConfig(
          modelPath: modelPath!,
          libraryPath: libraryPath,
          contextSize: 512,
        ),
      );

      await engine.load();
      expect(engine.isLoaded, isTrue);

      const request = LlmRequest(
        messages: [
          LlmMessage.system('You are essenseOS.'),
          LlmMessage.user('olá!'),
        ],
        config: LlmGenerationConfig(maxTokens: 16, seed: 7),
      );

      final first = await engine.generate(request).toList();
      expect(first, isNotEmpty, reason: 'no pieces were streamed');

      // A second generation must work on the same handle (context reset).
      final second = await engine.generate(request).toList();
      expect(second, isNotEmpty);

      await engine.dispose();
      expect(engine.isLoaded, isFalse);
    },
    skip: configured
        ? false
        : 'set ESSENSE_SMOKE_MODEL and ESSENSE_SMOKE_LIB to run',
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
