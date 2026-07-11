import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/genui/genui_document.dart';
import 'package:nubank_shortener/essenseos/genui/genui_parser.dart';

void main() {
  const parser = GenUiParser();

  group('GenUiParser', () {
    test('parses a bare JSON screen', () {
      final document = parser.parse('''
{"type": "screen", "title": "Home", "root": {"type": "text", "value": "oi"}}
''');
      expect(document.title, 'Home');
      expect(document.root.type, 'text');
      expect(document.root.stringAttr('value'), 'oi');
    });

    test('parses JSON wrapped in a fenced code block with prose around', () {
      final document = parser.parse('''
Claro! Aqui está a tela:

```json
{"type": "screen", "title": "Notas", "root": {"type": "column"}}
```

Espero que ajude!
''');
      expect(document.title, 'Notas');
    });

    test('parses JSON preceded by prose without fences', () {
      final document = parser.parse(
        'Segue a interface: {"type": "column", "children": '
        '[{"type": "text", "value": "a}b{"}]} obrigado',
      );
      expect(document.root.type, 'column');
      expect(document.root.children.single.stringAttr('value'), 'a}b{');
    });

    test('accepts a bare component as the root', () {
      final document = parser.parse('{"type": "text", "value": "solto"}');
      expect(document.title, isNull);
      expect(document.root.type, 'text');
    });

    test('throws when there is no JSON at all', () {
      expect(
        () => parser.parse('desculpe, não consigo fazer isso'),
        throwsA(isA<GenUiParseException>()),
      );
    });

    test('throws on malformed JSON', () {
      expect(
        () => parser.parse('{"type": "screen", "root": {'),
        throwsA(isA<GenUiParseException>()),
      );
    });

    test('throws when screen is missing its root', () {
      expect(
        () => parser.parse('{"type": "screen", "title": "x"}'),
        throwsA(isA<GenUiParseException>()),
      );
    });

    test('handles escaped quotes inside strings during extraction', () {
      final json = GenUiParser.extractJsonObject(
        r'{"type": "text", "value": "citou \"algo\" aqui"}',
      );
      expect(json, isNotNull);
      final document = parser.parse(json!);
      expect(document.root.stringAttr('value'), 'citou "algo" aqui');
    });
  });
}
