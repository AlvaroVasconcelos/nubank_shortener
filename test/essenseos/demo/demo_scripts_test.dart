import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/demo/demo_scripts.dart';
import 'package:nubank_shortener/essenseos/genui/genui_parser.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';

LlmRequest requestWith(String message) =>
    LlmRequest(messages: [LlmMessage.user(message)]);

void main() {
  const parser = GenUiParser();

  group('demoScriptResolver', () {
    test('every scripted intent produces parseable GenUI', () {
      final intents = [
        'O usuário acabou de ligar o dispositivo. Mostre a tela inicial.',
        'quero criar uma nota',
        'preciso de um timer de 10 minutos',
        'algo totalmente aleatório',
      ];
      for (final intent in intents) {
        final output = demoScriptResolver(requestWith(intent));
        expect(
          () => parser.parse(output),
          returnsNormally,
          reason: 'intent "$intent" gerou GenUI inválida',
        );
      }
    });

    test('create_note event echoes the typed title back', () {
      final event = jsonEncode({
        'event': 'action',
        'name': 'create_note',
        'payload': <String, Object?>{},
        'inputs': {'note_title': 'Comprar café', 'note_body': '...'},
      });
      final output = demoScriptResolver(requestWith(event));
      final document = parser.parse(output);

      expect(output, contains('Comprar café'));
      expect(document.title, 'Notas');
    });

    test('action round-trip: start_timer uses the minutes input', () {
      final event = jsonEncode({
        'event': 'action',
        'name': 'start_timer',
        'payload': <String, Object?>{},
        'inputs': {'timer_minutes': '25'},
      });
      final output = demoScriptResolver(requestWith(event));
      final document = parser.parse(output);

      expect(document.title, 'Timer');
      expect(output, contains('25'));
    });
  });
}
