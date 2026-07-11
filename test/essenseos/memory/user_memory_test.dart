import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory.dart';

void main() {
  group('UserMemory', () {
    test('starts empty and produces no prompt section', () {
      const memory = UserMemory();
      expect(memory.isEmpty, isTrue);
      expect(memory.toPromptSection(), isEmpty);
    });

    test('records intents keeping only the most recent ones', () {
      var memory = const UserMemory();
      for (var i = 0; i < UserMemory.maxRecentIntents + 3; i++) {
        memory = memory.recordIntent('intent $i');
      }
      expect(memory.recentIntents, hasLength(UserMemory.maxRecentIntents));
      expect(memory.recentIntents.first, 'intent 3');
      expect(
        memory.interactionCount,
        UserMemory.maxRecentIntents + 3,
      );
    });

    test('records and ranks actions', () {
      final memory = const UserMemory()
          .recordAction('create_note')
          .recordAction('start_timer')
          .recordAction('create_note');
      expect(memory.actionCounts['create_note'], 2);
      expect(memory.topActions.first.key, 'create_note');
    });

    test('withFacts dedupes, trims and caps', () {
      final facts = [
        for (var i = 0; i < UserMemory.maxFacts + 4; i++) 'fato $i',
        'fato 0',
        '  ',
      ];
      final memory = const UserMemory().withFacts(facts);
      expect(memory.facts, hasLength(UserMemory.maxFacts));
      expect(memory.facts, isNot(contains('  ')));
      // Keeps the most recent when over the cap.
      expect(memory.facts.last, 'fato 0');
    });

    test('JSON roundtrip preserves everything', () {
      final memory = const UserMemory()
          .recordIntent('quero uma nota')
          .recordAction('create_note')
          .withFacts(['gosta de notas']);
      final restored = UserMemory.fromJson(memory.toJson());
      expect(restored, memory);
    });

    test('fromJson tolerates malformed data', () {
      final memory = UserMemory.fromJson(const {
        'facts': ['ok', 42, null],
        'actionCounts': {'a': 'não é int', 'b': 2},
        'recentIntents': 'não é lista',
        'interactionCount': 'nope',
      });
      expect(memory.facts, ['ok']);
      expect(memory.actionCounts, {'b': 2});
      expect(memory.recentIntents, isEmpty);
      expect(memory.interactionCount, 0);
    });

    test('prompt section carries facts, top actions and intents', () {
      final memory = const UserMemory()
          .recordIntent('criar nota de estudo')
          .recordAction('create_note')
          .withFacts(['prefere tom informal']);
      final section = memory.toPromptSection();
      expect(section, contains('prefere tom informal'));
      expect(section, contains('create_note (1x)'));
      expect(section, contains('criar nota de estudo'));
    });
  });
}
