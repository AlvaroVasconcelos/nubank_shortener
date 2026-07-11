import 'package:equatable/equatable.dart';

/// Everything essenseOS has learned about its user, kept 100% on-device.
///
/// Two kinds of knowledge coexist:
/// - [facts]: natural-language observations distilled by the local model
///   ("prefere respostas curtas", "usa timers de 25 min para estudar");
/// - [actionCounts] / [recentIntents]: deterministic usage signals
///   collected by the shell without any model involvement.
///
/// Both are injected into the system prompt so every generated screen
/// can adapt layout, content and tone to this specific user.
class UserMemory extends Equatable {
  const UserMemory({
    this.facts = const <String>[],
    this.actionCounts = const <String, int>{},
    this.recentIntents = const <String>[],
    this.interactionCount = 0,
  });

  factory UserMemory.fromJson(Map<String, Object?> json) {
    final facts = json['facts'];
    final counts = json['actionCounts'];
    final intents = json['recentIntents'];
    return UserMemory(
      facts: [
        if (facts is List)
          for (final fact in facts)
            if (fact is String) fact,
      ],
      actionCounts: {
        if (counts is Map)
          for (final entry in counts.entries)
            if (entry.value is int) '${entry.key}': entry.value! as int,
      },
      recentIntents: [
        if (intents is List)
          for (final intent in intents)
            if (intent is String) intent,
      ],
      interactionCount: json['interactionCount'] is int
          ? json['interactionCount']! as int
          : 0,
    );
  }

  /// Observations distilled by the model, newest last.
  final List<String> facts;

  /// How many times each GenUI action name was triggered.
  final Map<String, int> actionCounts;

  /// The latest free-form intents, oldest first.
  final List<String> recentIntents;

  /// Total user interactions ever recorded (intents + actions).
  final int interactionCount;

  /// Upper bounds keeping the profile small enough for small models.
  static const maxFacts = 12;
  static const maxRecentIntents = 8;

  bool get isEmpty =>
      facts.isEmpty && actionCounts.isEmpty && recentIntents.isEmpty;

  Map<String, Object?> toJson() => {
    'facts': facts,
    'actionCounts': actionCounts,
    'recentIntents': recentIntents,
    'interactionCount': interactionCount,
  };

  UserMemory copyWith({
    List<String>? facts,
    Map<String, int>? actionCounts,
    List<String>? recentIntents,
    int? interactionCount,
  }) {
    return UserMemory(
      facts: facts ?? this.facts,
      actionCounts: actionCounts ?? this.actionCounts,
      recentIntents: recentIntents ?? this.recentIntents,
      interactionCount: interactionCount ?? this.interactionCount,
    );
  }

  /// Records a free-form user intent.
  UserMemory recordIntent(String intent) {
    final intents = [...recentIntents, intent];
    if (intents.length > maxRecentIntents) {
      intents.removeRange(0, intents.length - maxRecentIntents);
    }
    return copyWith(
      recentIntents: intents,
      interactionCount: interactionCount + 1,
    );
  }

  /// Records a GenUI action being triggered.
  UserMemory recordAction(String actionName) {
    return copyWith(
      actionCounts: {
        ...actionCounts,
        actionName: (actionCounts[actionName] ?? 0) + 1,
      },
      interactionCount: interactionCount + 1,
    );
  }

  /// Replaces the distilled facts (deduplicated, capped at [maxFacts],
  /// keeping the most recent ones — a repeated fact counts as recent).
  UserMemory withFacts(List<String> newFacts) {
    final unique = <String>[];
    for (final fact in newFacts) {
      final trimmed = fact.trim();
      if (trimmed.isEmpty) continue;
      unique
        ..remove(trimmed)
        ..add(trimmed);
    }
    if (unique.length > maxFacts) {
      unique.removeRange(0, unique.length - maxFacts);
    }
    return copyWith(facts: unique);
  }

  /// The action names the user triggers the most, most used first.
  List<MapEntry<String, int>> get topActions {
    final entries = actionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  /// Renders the profile as the system-prompt section the model reads.
  /// Returns an empty string when nothing was learned yet.
  String toPromptSection() {
    if (isEmpty) return '';
    final buffer = StringBuffer(
      '\nUser profile (learned on-device; personalize layout, content, '
      'suggestions and tone with it):\n',
    );
    for (final fact in facts) {
      buffer.writeln('- $fact');
    }
    final top = topActions.take(5).toList();
    if (top.isNotEmpty) {
      final rendered = top.map((e) => '${e.key} (${e.value}x)').join(', ');
      buffer.writeln('Most used actions: $rendered');
    }
    if (recentIntents.isNotEmpty) {
      buffer.writeln('Recent requests: ${recentIntents.join('; ')}');
    }
    return buffer.toString();
  }

  @override
  List<Object?> get props => [
    facts,
    actionCounts,
    recentIntents,
    interactionCount,
  ];
}
