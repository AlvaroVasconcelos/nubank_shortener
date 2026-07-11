import 'package:equatable/equatable.dart';

/// The author of a [LlmMessage] in a conversation.
enum LlmRole {
  /// Instructions that define the assistant behavior.
  system,

  /// A message written by the user (or emitted by the shell on their behalf).
  user,

  /// A message produced by the model.
  assistant,
}

/// A single message in a conversation with the model.
class LlmMessage extends Equatable {
  const LlmMessage({required this.role, required this.content});

  /// Creates a [LlmRole.system] message.
  const LlmMessage.system(String content)
    : this(role: LlmRole.system, content: content);

  /// Creates a [LlmRole.user] message.
  const LlmMessage.user(String content)
    : this(role: LlmRole.user, content: content);

  /// Creates a [LlmRole.assistant] message.
  const LlmMessage.assistant(String content)
    : this(role: LlmRole.assistant, content: content);

  final LlmRole role;
  final String content;

  @override
  List<Object?> get props => [role, content];
}

/// Sampling and decoding parameters for a generation.
class LlmGenerationConfig extends Equatable {
  const LlmGenerationConfig({
    this.temperature = 0.7,
    this.topP = 0.95,
    this.maxTokens = 1024,
    this.seed,
  });

  final double temperature;
  final double topP;

  /// Upper bound of tokens generated in a single completion.
  final int maxTokens;

  /// Optional seed for reproducible sampling.
  final int? seed;

  @override
  List<Object?> get props => [temperature, topP, maxTokens, seed];
}

/// Everything an `LlmEngine` needs to produce a completion.
class LlmRequest extends Equatable {
  const LlmRequest({
    required this.messages,
    this.config = const LlmGenerationConfig(),
  });

  /// Conversation history, oldest first.
  final List<LlmMessage> messages;

  final LlmGenerationConfig config;

  /// The most recent user message, if any.
  LlmMessage? get lastUserMessage {
    for (final message in messages.reversed) {
      if (message.role == LlmRole.user) return message;
    }
    return null;
  }

  @override
  List<Object?> get props => [messages, config];
}
