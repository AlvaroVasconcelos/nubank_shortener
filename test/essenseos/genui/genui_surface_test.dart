import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/genui/genui_document.dart';
import 'package:nubank_shortener/essenseos/genui/genui_parser.dart';
import 'package:nubank_shortener/essenseos/genui/genui_surface.dart';

Future<void> pumpSurface(
  WidgetTester tester,
  String json, {
  required GenUiActionHandler onAction,
}) async {
  final document = const GenUiParser().parse(json);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: GenUiSurface(document: document, onAction: onAction),
      ),
    ),
  );
}

void main() {
  group('GenUiSurface', () {
    testWidgets('renders text, cards and tiles', (tester) async {
      await pumpSurface(
        tester,
        '''
{
  "type": "screen",
  "title": "Home",
  "root": {
    "type": "column",
    "children": [
      {"type": "text", "value": "Bem-vindo", "style": "title"},
      {
        "type": "card",
        "children": [
          {"type": "listTile", "title": "Criar nota", "leadingIcon": "note"}
        ]
      }
    ]
  }
}
''',
        onAction: (_) {},
      );
      expect(find.text('Bem-vindo'), findsOneWidget);
      expect(find.text('Criar nota'), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);
      expect(find.byType(ListTile), findsOneWidget);
    });

    testWidgets('button tap dispatches action with typed inputs', (
      tester,
    ) async {
      GenUiAction? received;
      await pumpSurface(
        tester,
        '''
{
  "type": "column",
  "children": [
    {"type": "textField", "id": "note_title", "label": "Título"},
    {
      "type": "button",
      "label": "Salvar",
      "onTap": {"action": "create_note", "payload": {"kind": "note"}}
    }
  ]
}
''',
        onAction: (action) => received = action,
      );

      await tester.enterText(find.byType(TextField), 'Comprar café');
      await tester.tap(find.text('Salvar'));
      await tester.pump();

      expect(received, isNotNull);
      expect(received!.name, 'create_note');
      expect(received!.payload, {'kind': 'note'});
      expect(received!.inputs, {'note_title': 'Comprar café'});
    });

    testWidgets('switch state is collected into action inputs', (tester) async {
      GenUiAction? received;
      await pumpSurface(
        tester,
        '''
{
  "type": "column",
  "children": [
    {"type": "switch", "id": "sound", "label": "Som", "value": false},
    {"type": "button", "label": "Ok", "onTap": "confirm"}
  ]
}
''',
        onAction: (action) => received = action,
      );

      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      await tester.tap(find.text('Ok'));
      await tester.pump();

      expect(received!.inputs, {'sound': true});
    });

    testWidgets('unknown component renders a placeholder, not a crash', (
      tester,
    ) async {
      await pumpSurface(
        tester,
        '{"type": "hologram3d", "value": "??"}',
        onAction: (_) {},
      );
      expect(
        find.textContaining('Componente desconhecido'),
        findsOneWidget,
      );
    });

    testWidgets('listTile onTap dispatches its action', (tester) async {
      GenUiAction? received;
      await pumpSurface(
        tester,
        '''
{
  "type": "list",
  "children": [
    {"type": "listTile", "title": "Notas", "onTap": {"action": "open_notes"}}
  ]
}
''',
        onAction: (action) => received = action,
      );
      await tester.tap(find.text('Notas'));
      await tester.pump();
      expect(received!.name, 'open_notes');
    });
  });
}
