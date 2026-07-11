import 'package:nubank_shortener/essenseos/llm/llm_message.dart';

/// Converts a chat transcript into the single prompt string a base
/// llama.cpp completion expects.
///
/// Different GGUF models are trained with different chat markups, so the
/// template is pluggable on `LlamaCppEngine`.
// ignore: one_member_abstracts
abstract class PromptTemplate {
  /// Renders [messages] into a prompt that ends ready for the assistant
  /// to speak (i.e. includes the assistant header of the next turn).
  String render(List<LlmMessage> messages);
}

/// The ChatML template used by Qwen, SmolLM, and many instruct models:
///
/// ```text
/// <|im_start|>system
/// ...<|im_end|>
/// <|im_start|>user
/// ...<|im_end|>
/// <|im_start|>assistant
/// ```
class ChatMlTemplate implements PromptTemplate {
  const ChatMlTemplate();

  static const Map<LlmRole, String> _roleNames = {
    LlmRole.system: 'system',
    LlmRole.user: 'user',
    LlmRole.assistant: 'assistant',
  };

  @override
  String render(List<LlmMessage> messages) {
    final buffer = StringBuffer();
    for (final message in messages) {
      buffer
        ..write('<|im_start|>')
        ..writeln(_roleNames[message.role])
        ..write(message.content)
        ..writeln('<|im_end|>');
    }
    buffer.write('<|im_start|>assistant\n');
    return buffer.toString();
  }
}
