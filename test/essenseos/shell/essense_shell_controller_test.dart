import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/genui/genui_document.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/llm/scripted_llm_engine.dart';
import 'package:nubank_shortener/essenseos/memory/memory_learner.dart';
import 'package:nubank_shortener/essenseos/memory/memory_store.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory_service.dart';
import 'package:nubank_shortener/essenseos/shell/essense_shell_controller.dart';

const _screenJson =
    '{"type": "screen", "title": "Tela", "root": {"type": "text", '
    '"value": "oi"}}';

ScriptedLlmEngine engineReturning(String completion) =>
    ScriptedLlmEngine(resolver: (_) => completion);

void main() {
  group('EssenseShellController', () {
    test('boot loads the engine and renders the boot screen', () async {
      final controller = EssenseShellController(
        engine: engineReturning(_screenJson),
      );
      await controller.boot();

      expect(controller.status, EssenseShellStatus.ready);
      expect(controller.document?.title, 'Tela');
      expect(controller.history.first.role, LlmRole.user);
      expect(controller.history.last.role, LlmRole.assistant);
    });

    test('submitIntent appends to history and updates the document', () async {
      final seen = <String>[];
      final engine = ScriptedLlmEngine(
        resolver: (request) {
          seen.add(request.lastUserMessage!.content);
          return _screenJson;
        },
      );
      final controller = EssenseShellController(engine: engine)
        ..addListener(() {});
      await engine.load();

      await controller.submitIntent('quero uma nota');

      expect(seen, ['quero uma nota']);
      expect(controller.status, EssenseShellStatus.ready);
      expect(controller.document, isNotNull);
    });

    test('blank intents are ignored', () async {
      final engine = engineReturning(_screenJson);
      final controller = EssenseShellController(engine: engine);
      await engine.load();

      await controller.submitIntent('   ');

      expect(controller.status, EssenseShellStatus.idle);
      expect(controller.history, isEmpty);
    });

    test('handleAction forwards the event as structured JSON', () async {
      String? received;
      final engine = ScriptedLlmEngine(
        resolver: (request) {
          received = request.lastUserMessage!.content;
          return _screenJson;
        },
      );
      final controller = EssenseShellController(engine: engine);
      await engine.load();

      await controller.handleAction(
        const GenUiAction(
          name: 'create_note',
          payload: {'kind': 'note'},
          inputs: {'note_title': 'Café'},
        ),
      );

      final event = jsonDecode(received!) as Map<String, Object?>;
      expect(event['event'], 'action');
      expect(event['name'], 'create_note');
      expect(event['payload'], {'kind': 'note'});
      expect(event['inputs'], {'note_title': 'Café'});
    });

    test('invalid model output sets error state and retry recovers', () async {
      var calls = 0;
      final engine = ScriptedLlmEngine(
        resolver: (_) {
          calls++;
          return calls == 1 ? 'não vou gerar JSON hoje' : _screenJson;
        },
      );
      final controller = EssenseShellController(engine: engine);
      await engine.load();

      await controller.submitIntent('oi');
      expect(controller.status, EssenseShellStatus.error);
      expect(controller.errorMessage, contains('GenUiParseException'));

      await controller.retry();
      expect(controller.status, EssenseShellStatus.ready);
      expect(controller.document?.title, 'Tela');
    });

    test('learned profile is injected into the system prompt', () async {
      final prompts = <String>[];
      final engine = ScriptedLlmEngine(
        resolver: (request) {
          prompts.add(request.messages.first.content);
          return _screenJson;
        },
      );
      final memory = UserMemoryService(
        store: InMemoryMemoryStore(
          const UserMemory().withFacts(['prefere tom informal']),
        ),
      );
      final controller = EssenseShellController(
        engine: engine,
        memory: memory,
      );

      await controller.boot();

      expect(prompts.single, contains('prefere tom informal'));
    });

    test('boot intent is not recorded as a usage signal', () async {
      final store = InMemoryMemoryStore();
      final controller = EssenseShellController(
        engine: engineReturning(_screenJson),
        memory: UserMemoryService(store: store),
      );

      await controller.boot();
      await controller.submitIntent('quero uma nota');

      final persisted = await store.load();
      expect(persisted.recentIntents, ['quero uma nota']);
      expect(persisted.interactionCount, 1);
    });

    test('distillation runs after enough interactions and feeds the '
        'next prompt', () async {
      final prompts = <String>[];
      final engine = ScriptedLlmEngine(
        resolver: (request) {
          final system = request.messages.first.content;
          if (system == memoryDistillSystemPrompt) {
            return '{"facts": ["adora notas"]}';
          }
          prompts.add(system);
          return _screenJson;
        },
      );
      final controller = EssenseShellController(
        engine: engine,
        memory: UserMemoryService(
          store: InMemoryMemoryStore(),
          learner: LlmMemoryLearner(engine: engine),
          learnEvery: 2,
        ),
      );
      await engine.load();

      await controller.submitIntent('cria uma nota');
      await controller.submitIntent('outra nota');
      // Learning is fire-and-forget; let the microtask queue drain.
      await Future<void>.delayed(Duration.zero);
      await controller.submitIntent('mostra minhas notas');

      expect(controller.userMemory?.facts, ['adora notas']);
      expect(prompts.last, contains('adora notas'));
    });

    test('history is trimmed to the configured limit', () async {
      final engine = engineReturning(_screenJson);
      final controller = EssenseShellController(
        engine: engine,
        historyLimit: 4,
      );
      await engine.load();

      for (var i = 0; i < 6; i++) {
        await controller.submitIntent('intenção $i');
      }

      expect(controller.history.length, lessThanOrEqualTo(5));
    });
  });
}
