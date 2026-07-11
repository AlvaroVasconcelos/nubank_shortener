import 'package:flutter_test/flutter_test.dart';
import 'package:nubank_shortener/essenseos/memory/memory_store.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharedPreferencesMemoryStore', () {
    test('returns an empty memory on first run', () async {
      SharedPreferences.setMockInitialValues({});
      const store = SharedPreferencesMemoryStore();
      final memory = await store.load();
      expect(memory.isEmpty, isTrue);
    });

    test('persists and restores the profile', () async {
      SharedPreferences.setMockInitialValues({});
      const store = SharedPreferencesMemoryStore();
      final memory = const UserMemory()
          .recordIntent('quero um timer')
          .recordAction('start_timer')
          .withFacts(['usa timers de estudo']);

      await store.save(memory);
      final restored = await store.load();

      expect(restored, memory);
    });

    test('recovers from corrupted storage', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesMemoryStore.storageKey: '{isso não é json',
      });
      const store = SharedPreferencesMemoryStore();
      final memory = await store.load();
      expect(memory.isEmpty, isTrue);
    });
  });
}
