import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/llm/llm_engine.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/llm/scripted_llm_engine.dart';

void main() {
  group('ScriptedLlmEngine', () {
    test('streams the scripted completion in chunks', () async {
      final engine = ScriptedLlmEngine(
        resolver: (_) => 'abcdefghij',
        chunkSize: 3,
      );
      await engine.load();

      final pieces = await engine
          .generate(const LlmRequest(messages: [LlmMessage.user('oi')]))
          .toList();

      expect(pieces, ['abc', 'def', 'ghi', 'j']);
      expect(pieces.join(), 'abcdefghij');
    });

    test('resolver sees the request', () async {
      final engine = ScriptedLlmEngine(
        resolver: (request) => 'eco: ${request.lastUserMessage?.content}',
      );
      await engine.load();

      final output = await engine
          .generate(
            const LlmRequest(
              messages: [
                LlmMessage.system('regras'),
                LlmMessage.user('primeira'),
                LlmMessage.assistant('resposta'),
                LlmMessage.user('última'),
              ],
            ),
          )
          .join();

      expect(output, 'eco: última');
    });

    test('throws when generating before load', () {
      final engine = ScriptedLlmEngine(resolver: (_) => 'x');
      expect(
        () => engine.generate(const LlmRequest(messages: [])).toList(),
        throwsA(isA<LlmEngineException>()),
      );
    });

    test('cannot be used after dispose', () async {
      final engine = ScriptedLlmEngine(resolver: (_) => 'x');
      await engine.load();
      await engine.dispose();
      expect(engine.isLoaded, isFalse);
      expect(engine.load, throwsA(isA<LlmEngineException>()));
    });
  });
}
