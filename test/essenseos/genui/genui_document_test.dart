import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/genui/genui_document.dart';

void main() {
  group('GenUiNode', () {
    test('separates type, attrs and children', () {
      final node = GenUiNode.fromJson(const {
        'type': 'button',
        'label': 'Salvar',
        'children': [
          {'type': 'icon', 'name': 'check'},
        ],
      });
      expect(node.type, 'button');
      expect(node.attrs, {'label': 'Salvar'});
      expect(node.children.single.type, 'icon');
    });

    test('ignores malformed children instead of crashing', () {
      final node = GenUiNode.fromJson(const {
        'type': 'column',
        'children': [
          'não sou um objeto',
          42,
          {'type': 'text', 'value': 'ok'},
        ],
      });
      expect(node.children, hasLength(1));
      expect(node.children.single.type, 'text');
    });

    test('throws when type is missing', () {
      expect(
        () => GenUiNode.fromJson(const {'value': 'sem tipo'}),
        throwsA(isA<GenUiParseException>()),
      );
    });

    test('stringAttr stringifies non-string scalars', () {
      final node = GenUiNode.fromJson(const {'type': 'text', 'value': 42});
      expect(node.stringAttr('value'), '42');
    });
  });

  group('GenUiAction.maybeFromSpec', () {
    test('accepts a plain action name', () {
      final action = GenUiAction.maybeFromSpec('create_note');
      expect(action, const GenUiAction(name: 'create_note'));
    });

    test('accepts the object form with payload', () {
      final action = GenUiAction.maybeFromSpec(const {
        'action': 'open_app',
        'payload': {'app': 'notes'},
      });
      expect(action!.name, 'open_app');
      expect(action.payload, {'app': 'notes'});
    });

    test('rejects specs without a usable name', () {
      expect(GenUiAction.maybeFromSpec(null), isNull);
      expect(GenUiAction.maybeFromSpec(''), isNull);
      expect(
        GenUiAction.maybeFromSpec(const {'payload': <String, Object?>{}}),
        isNull,
      );
      expect(GenUiAction.maybeFromSpec(123), isNull);
    });

    test('withInputs attaches collected input values', () {
      const action = GenUiAction(name: 'save');
      final withInputs = action.withInputs(const {'title': 'oi'});
      expect(withInputs.inputs, {'title': 'oi'});
      expect(withInputs.name, 'save');
    });
  });
}
