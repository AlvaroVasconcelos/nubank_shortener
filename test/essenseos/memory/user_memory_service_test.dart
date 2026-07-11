import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/memory/memory_learner.dart';
import 'package:nubank_shortener/essenseos/memory/memory_store.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory_service.dart';

class _FakeLearner implements MemoryLearner {
  _FakeLearner(this.factsToReturn);

  List<String>? factsToReturn;
  int calls = 0;

  @override
  Future<List<String>?> distill({
    required UserMemory memory,
    required List<LlmMessage> transcript,
  }) async {
    calls++;
    return factsToReturn;
  }
}

void main() {
  group('UserMemoryService', () {
    test('initialize restores the persisted profile', () async {
      final store = InMemoryMemoryStore(
        const UserMemory().withFacts(['fato antigo']),
      );
      final service = UserMemoryService(store: store);
      await service.initialize();
      expect(service.memory.facts, ['fato antigo']);
    });

    test('recording signals persists immediately', () async {
      final store = InMemoryMemoryStore();
      final service = UserMemoryService(store: store);
      await service.initialize();

      await service.recordIntent('quero uma nota');
      await service.recordAction('create_note');

      final persisted = await store.load();
      expect(persisted.recentIntents, ['quero uma nota']);
      expect(persisted.actionCounts, {'create_note': 1});
    });

    test('shouldLearn respects the cadence', () async {
      final learner = _FakeLearner(['fato']);
      final service = UserMemoryService(
        store: InMemoryMemoryStore(),
        learner: learner,
        learnEvery: 2,
      );
      await service.initialize();

      await service.recordIntent('um');
      expect(service.shouldLearn, isFalse);
      await service.recordIntent('dois');
      expect(service.shouldLearn, isTrue);

      await service.learn(const [LlmMessage.user('dois')]);
      expect(service.shouldLearn, isFalse);
      expect(service.memory.facts, ['fato']);
    });

    test('failed distillation keeps the previous facts', () async {
      final learner = _FakeLearner(null);
      final store = InMemoryMemoryStore(
        const UserMemory().withFacts(['fato que fica']),
      );
      final service = UserMemoryService(
        store: store,
        learner: learner,
        learnEvery: 1,
      );
      await service.initialize();
      await service.recordIntent('oi');

      final changed = await service.learn(const [LlmMessage.user('oi')]);

      expect(changed, isFalse);
      expect(service.memory.facts, ['fato que fica']);
    });

    test('without a learner it never asks to learn', () async {
      final service = UserMemoryService(store: InMemoryMemoryStore());
      await service.initialize();
      await service.recordIntent('oi');
      expect(service.shouldLearn, isFalse);
      expect(
        await service.learn(const [LlmMessage.user('oi')]),
        isFalse,
      );
    });
  });
}
