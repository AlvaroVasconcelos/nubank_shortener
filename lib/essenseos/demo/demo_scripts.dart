import 'dart:convert';

import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/memory/memory_learner.dart';

/// Scripted "model" used by the demo entrypoint: answers like a real
/// local LLM would (GenUI JSON, sometimes wrapped in a code fence), so
/// the whole pipeline — streaming, extraction, parsing, rendering,
/// action round-trips — runs without a GGUF model.
String demoScriptResolver(LlmRequest request) {
  final message = request.lastUserMessage?.content ?? '';
  final lower = message.toLowerCase();

  if (request.messages.isNotEmpty &&
      request.messages.first.content == memoryDistillSystemPrompt) {
    return _distilledFacts(message);
  }

  final event = _tryDecodeEvent(message);
  if (event != null) {
    return _eventScreen(event);
  }
  if (lower.contains('ligou o dispositivo')) {
    return _bootScreen;
  }
  if (lower.contains('nota')) {
    return _noteEditorScreen;
  }
  if (lower.contains('timer') ||
      lower.contains('temporizador') ||
      lower.contains('alarme')) {
    return _timerScreen;
  }
  return _fallbackScreen(message);
}

/// Fakes the profile distillation: derives simple facts from the usage
/// summary the learner sends, mimicking what a real model would return.
String _distilledFacts(String payload) {
  final facts = <String>[];
  final lower = payload.toLowerCase();
  if (lower.contains('nota')) {
    facts.add('Gosta de criar notas rápidas');
  }
  if (lower.contains('timer') || lower.contains('temporizador')) {
    facts.add('Usa timers com frequência');
  }
  facts.add('Prefere interações em português');
  return jsonEncode({'facts': facts});
}

Map<String, Object?>? _tryDecodeEvent(String message) {
  if (!message.trimLeft().startsWith('{')) return null;
  try {
    final decoded = jsonDecode(message);
    if (decoded is Map<String, Object?> && decoded['event'] == 'action') {
      return decoded;
    }
  } on FormatException {
    return null;
  }
  return null;
}

String _eventScreen(Map<String, Object?> event) {
  final inputs = event['inputs'];
  final title = inputs is Map ? inputs['note_title'] : null;
  final noteTitle = (title is String && title.isNotEmpty)
      ? title
      : 'Nota sem título';
  if (event['name'] == 'create_note') {
    return jsonEncode({
      'type': 'screen',
      'title': 'Notas',
      'root': {
        'type': 'column',
        'children': [
          {'type': 'text', 'value': 'Nota criada!', 'style': 'title'},
          {
            'type': 'card',
            'children': [
              {
                'type': 'listTile',
                'title': noteTitle,
                'subtitle': 'agora mesmo',
                'leadingIcon': 'note',
              },
            ],
          },
          {
            'type': 'button',
            'label': 'Nova nota',
            'style': 'secondary',
            'onTap': {'action': 'new_note'},
          },
        ],
      },
    });
  }
  if (event['name'] == 'new_note') {
    return _noteEditorScreen;
  }
  if (event['name'] == 'new_timer') {
    return _timerScreen;
  }
  if (event['name'] == 'start_timer') {
    final minutes = inputs is Map ? inputs['timer_minutes'] : null;
    return _runningTimerScreen(
      (minutes is String && minutes.isNotEmpty) ? minutes : '5',
    );
  }
  return _fallbackScreen('ação "${event['name']}"');
}

const _bootScreen = '''
```json
{
  "type": "screen",
  "title": "essenseOS",
  "root": {
    "type": "column",
    "children": [
      {"type": "text", "value": "Bem-vindo de volta 👋", "style": "title"},
      {
        "type": "text",
        "value": "Me diga o que você quer fazer e eu desenho a interface.",
        "style": "body"
      },
      {"type": "spacer", "height": 8},
      {
        "type": "card",
        "children": [
          {"type": "text", "value": "Sugestões", "style": "subtitle"},
          {
            "type": "listTile",
            "title": "Criar uma nota",
            "leadingIcon": "note",
            "onTap": {"action": "new_note"}
          },
          {
            "type": "listTile",
            "title": "Iniciar um timer",
            "leadingIcon": "timer",
            "onTap": {"action": "new_timer"}
          }
        ]
      }
    ]
  }
}
```''';

const _noteEditorScreen = '''
{
  "type": "screen",
  "title": "Nova nota",
  "root": {
    "type": "column",
    "children": [
      {"type": "text", "value": "Criar nota", "style": "title"},
      {"type": "textField", "id": "note_title", "label": "Título"},
      {
        "type": "textField",
        "id": "note_body",
        "label": "Conteúdo",
        "hint": "Escreva sua nota…"
      },
      {
        "type": "button",
        "label": "Salvar nota",
        "style": "primary",
        "onTap": {"action": "create_note"}
      }
    ]
  }
}''';

const _timerScreen = '''
{
  "type": "screen",
  "title": "Timer",
  "root": {
    "type": "column",
    "children": [
      {"type": "text", "value": "Novo timer", "style": "title"},
      {"type": "textField", "id": "timer_minutes", "label": "Minutos"},
      {"type": "switch", "id": "timer_sound", "label": "Tocar som", "value": true},
      {
        "type": "button",
        "label": "Iniciar",
        "style": "primary",
        "onTap": {"action": "start_timer"}
      }
    ]
  }
}''';

String _runningTimerScreen(String minutes) => jsonEncode({
  'type': 'screen',
  'title': 'Timer',
  'root': {
    'type': 'column',
    'children': [
      {'type': 'icon', 'name': 'timer', 'size': 48},
      {
        'type': 'text',
        'value': 'Timer de $minutes min rodando',
        'style': 'title',
      },
      {'type': 'progress'},
      {
        'type': 'button',
        'label': 'Cancelar',
        'style': 'secondary',
        'onTap': {'action': 'cancel_timer'},
      },
    ],
  },
});

String _fallbackScreen(String intent) => jsonEncode({
  'type': 'screen',
  'title': 'essenseOS',
  'root': {
    'type': 'column',
    'children': [
      {
        'type': 'text',
        'value': 'Ainda estou aprendendo a fazer isso:',
        'style': 'subtitle',
      },
      {'type': 'text', 'value': '"$intent"', 'style': 'body'},
      {'type': 'spacer', 'height': 8},
      {
        'type': 'text',
        'value': 'Tente pedir uma nota ou um timer.',
        'style': 'caption',
      },
      {
        'type': 'row',
        'children': [
          {
            'type': 'button',
            'label': 'Nova nota',
            'style': 'secondary',
            'onTap': {'action': 'new_note'},
          },
          {
            'type': 'button',
            'label': 'Novo timer',
            'style': 'secondary',
            'onTap': {'action': 'new_timer'},
          },
        ],
      },
    ],
  },
});
