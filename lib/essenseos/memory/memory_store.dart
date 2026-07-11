import 'dart:convert';

import 'package:nubank_shortener/essenseos/memory/user_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the learned [UserMemory] between sessions.
abstract class MemoryStore {
  /// Loads the stored memory, or an empty one on first run.
  Future<UserMemory> load();

  /// Saves [memory], replacing whatever was stored.
  Future<void> save(UserMemory memory);
}

/// Volatile store for tests and previews.
class InMemoryMemoryStore implements MemoryStore {
  InMemoryMemoryStore([this._memory = const UserMemory()]);

  UserMemory _memory;

  @override
  Future<UserMemory> load() async => _memory;

  @override
  Future<void> save(UserMemory memory) async => _memory = memory;
}

/// Stores the profile as JSON in [SharedPreferences] — on-device only,
/// nothing ever leaves the machine.
class SharedPreferencesMemoryStore implements MemoryStore {
  const SharedPreferencesMemoryStore();

  static const storageKey = 'essenseos.user_memory';

  @override
  Future<UserMemory> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null) return const UserMemory();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return UserMemory.fromJson(decoded);
      }
    } on FormatException {
      // Corrupted storage: start over instead of crashing the shell.
    }
    return const UserMemory();
  }

  @override
  Future<void> save(UserMemory memory) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(memory.toJson()));
  }
}
