import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/llm/scripted_llm_engine.dart';
import 'package:nubank_shortener/essenseos/memory/memory_learner.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory.dart';

Future<ScriptedLlmEngine> loadedEngine(ScriptResolver resolver) async {
  final engine = ScriptedLlmEngine(resolver: resolver);
  await engine.load();
  return engine;
}

void main() {
  group('LlmMemoryLearner', () {
    test('sends the distill prompt and parses the returned facts', () async {
      LlmRequest? seen;
      final engine = await loadedEngine((request) {
        seen = request;
        return '{"facts": ["gosta de notas", "prefere tom informal"]}';
      });
      final learner = LlmMemoryLearner(engine: engine);

      final facts = await learner.distill(
        memory: const UserMemory().recordAction('create_note'),
        transcript: const [
          LlmMessage.user('quero uma nota'),
          LlmMessage.assistant('{"type": "screen"}'),
        ],
      );

      expect(facts, ['gosta de notas', 'prefere tom informal']);
      expect(seen!.messages.first.content, memoryDistillSystemPrompt);
      expect(seen!.messages.last.content, contains('create_note'));
      expect(seen!.messages.last.content, contains('quero uma nota'));
      // Assistant turns (big JSON screens) are not forwarded.
      expect(
        seen!.messages.last.content,
        isNot(contains('"type": "screen"')),
      );
    });

    test('returns null on non-JSON output instead of throwing', () async {
      final engine = await loadedEngine((_) => 'hoje não');
      final learner = LlmMemoryLearner(engine: engine);
      final facts = await learner.distill(
        memory: const UserMemory(),
        transcript: const [LlmMessage.user('oi')],
      );
      expect(facts, isNull);
    });

    test('returns null when the engine fails', () async {
      final engine = ScriptedLlmEngine(resolver: (_) => 'x');
      // Never loaded: generate() throws.
      final learner = LlmMemoryLearner(engine: engine);
      final facts = await learner.distill(
        memory: const UserMemory(),
        transcript: const [LlmMessage.user('oi')],
      );
      expect(facts, isNull);
    });

    test('truncates long messages and keeps only the latest ones', () async {
      LlmRequest? seen;
      final engine = await loadedEngine((request) {
        seen = request;
        return '{"facts": []}';
      });
      final learner = LlmMemoryLearner(
        engine: engine,
        maxTranscriptMessages: 2,
        maxMessageLength: 10,
      );

      await learner.distill(
        memory: const UserMemory(),
        transcript: [
          const LlmMessage.user('mensagem antiga que deve sumir'),
          const LlmMessage.user('penúltima'),
          LlmMessage.user('m' * 50),
        ],
      );

      final payload = seen!.messages.last.content;
      expect(payload, isNot(contains('mensagem antiga')));
      expect(payload, contains('penúltima'));
      expect(payload, contains('${'m' * 10}…'));
    });
  });
}
