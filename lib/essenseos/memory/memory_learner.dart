import 'dart:convert';

import 'package:nubank_shortener/essenseos/genui/genui_parser.dart';
import 'package:nubank_shortener/essenseos/llm/llm_engine.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory.dart';

/// System prompt of the profile-distillation request. The marker in the
/// first line also lets scripted engines recognize this request kind.
const memoryDistillSystemPrompt =
    '''
You are the essenseOS memory distiller.

You receive the user profile learned so far and the latest interactions
with the OS. Update the profile: keep facts that still hold, drop stale
or duplicated ones, add new observations about what the user likes,
does often, or how they prefer to be addressed (language, tone,
verbosity, favorite features, recurring habits).

Rules:
- Reply with exactly one JSON object: {"facts": ["...", "..."]}
- Each fact is one short sentence in the user's language.
- At most ${UserMemory.maxFacts} facts. Only include what future
  screens can actually use to serve this user better.
- No commentary outside the JSON.
''';

/// Distills durable observations about the user from recent activity.
// ignore: one_member_abstracts
abstract class MemoryLearner {
  /// Returns the updated fact list, or null when nothing could be
  /// learned (model failure, invalid output). Callers keep the previous
  /// facts on null — learning must never break the shell.
  Future<List<String>?> distill({
    required UserMemory memory,
    required List<LlmMessage> transcript,
  });
}

/// [MemoryLearner] that asks the same local [LlmEngine] powering the UI
/// to rewrite the profile.
class LlmMemoryLearner implements MemoryLearner {
  LlmMemoryLearner({
    required LlmEngine engine,
    this.maxTranscriptMessages = 10,
    this.maxMessageLength = 200,
  }) : _engine = engine;

  final LlmEngine _engine;

  /// How many of the latest user messages are shown to the distiller.
  final int maxTranscriptMessages;

  /// Long messages are truncated to keep the prompt small-model friendly.
  final int maxMessageLength;

  @override
  Future<List<String>?> distill({
    required UserMemory memory,
    required List<LlmMessage> transcript,
  }) async {
    try {
      final raw = await _engine
          .generate(
            LlmRequest(
              messages: [
                const LlmMessage.system(memoryDistillSystemPrompt),
                LlmMessage.user(_buildPayload(memory, transcript)),
              ],
              config: const LlmGenerationConfig(
                temperature: 0.2,
                maxTokens: 512,
              ),
            ),
          )
          .join();
      return _parseFacts(raw);
    } on Object {
      return null;
    }
  }

  String _buildPayload(UserMemory memory, List<LlmMessage> transcript) {
    final userMessages = transcript
        .where((message) => message.role == LlmRole.user)
        .toList();
    if (userMessages.length > maxTranscriptMessages) {
      userMessages.removeRange(
        0,
        userMessages.length - maxTranscriptMessages,
      );
    }
    final rendered = userMessages
        .map(
          (message) => message.content.length > maxMessageLength
              ? '- ${message.content.substring(0, maxMessageLength)}…'
              : '- ${message.content}',
        )
        .join('\n');
    final profile = jsonEncode({
      'current_facts': memory.facts,
      'most_used_actions': {
        for (final entry in memory.topActions.take(5)) entry.key: entry.value,
      },
    });
    return '$profile\n\nLatest interactions:\n$rendered';
  }

  static List<String>? _parseFacts(String raw) {
    final json = GenUiParser.extractJsonObject(raw);
    if (json == null) return null;
    try {
      final decoded = jsonDecode(json);
      if (decoded is! Map<String, Object?>) return null;
      final facts = decoded['facts'];
      if (facts is! List) return null;
      return [
        for (final fact in facts)
          if (fact is String) fact,
      ];
    } on FormatException {
      return null;
    }
  }
}
