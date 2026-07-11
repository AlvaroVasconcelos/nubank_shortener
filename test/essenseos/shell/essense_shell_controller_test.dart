import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/genui/genui_document.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/llm/scripted_llm_engine.dart';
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
