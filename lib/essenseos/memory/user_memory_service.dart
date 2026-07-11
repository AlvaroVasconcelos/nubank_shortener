import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/memory/memory_learner.dart';
import 'package:nubank_shortener/essenseos/memory/memory_store.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory.dart';

/// Front door of the personalization layer: records usage signals,
/// persists them, and periodically asks the [MemoryLearner] to distill
/// new facts about the user.
class UserMemoryService {
  UserMemoryService({
    required MemoryStore store,
    MemoryLearner? learner,
    this.learnEvery = 4,
  }) : _store = store,
       _learner = learner;

  final MemoryStore _store;
  final MemoryLearner? _learner;

  /// A distillation runs after every [learnEvery] user interactions.
  final int learnEvery;

  var _memory = const UserMemory();
  var _initialized = false;
  var _learning = false;
  var _interactionsSinceLearn = 0;

  /// The current profile snapshot.
  UserMemory get memory => _memory;

  /// Whether a distillation is currently running in the background.
  bool get isLearning => _learning;

  /// Loads the persisted profile. Safe to call more than once.
  Future<void> initialize() async {
    if (_initialized) return;
    _memory = await _store.load();
    _initialized = true;
  }

  /// Records a free-form user intent.
  Future<void> recordIntent(String intent) async {
    _memory = _memory.recordIntent(intent);
    _interactionsSinceLearn++;
    await _store.save(_memory);
  }

  /// Records a GenUI action the user triggered.
  Future<void> recordAction(String actionName) async {
    _memory = _memory.recordAction(actionName);
    _interactionsSinceLearn++;
    await _store.save(_memory);
  }

  /// Whether enough interactions happened to justify a distillation.
  bool get shouldLearn =>
      _learner != null && !_learning && _interactionsSinceLearn >= learnEvery;

  /// Distills new facts from [transcript] and persists them.
  ///
  /// Never throws: personalization is best-effort and must not take the
  /// shell down with it. Returns true when the profile changed.
  Future<bool> learn(List<LlmMessage> transcript) async {
    final learner = _learner;
    if (learner == null || _learning) return false;
    _learning = true;
    try {
      final facts = await learner.distill(
        memory: _memory,
        transcript: transcript,
      );
      if (facts == null) return false;
      _interactionsSinceLearn = 0;
      final updated = _memory.withFacts(facts);
      if (updated == _memory) return false;
      _memory = updated;
      await _store.save(_memory);
      return true;
    } on Object {
      return false;
    } finally {
      _learning = false;
    }
  }

  /// The profile section appended to the GenUI system prompt.
  String promptSection() => _memory.toPromptSection();
}
