import 'package:essense_llama/essense_llama.dart';
import 'package:nubank_shortener/essenseos/llm/llm_engine.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/llm/prompt_template.dart';

/// [LlmEngine] backed by llama.cpp embedded in-process, via the
/// `essense_llama` package.
///
/// This is a thin adapter: chat templating and essenseOS types on this
/// side, isolate management and native streaming inside [LlamaSession].
class LlamaCppEngine implements LlmEngine {
  LlamaCppEngine({
    required LlamaConfig config,
    this.template = const ChatMlTemplate(),
  }) : _session = LlamaSession(config);

  final LlamaSession _session;

  /// Chat markup understood by the loaded model.
  final PromptTemplate template;

  @override
  bool get isLoaded => _session.isLoaded;

  @override
  Future<void> load() async {
    try {
      await _session.load();
    } on LlamaException catch (error) {
      throw LlmEngineException(error.message, cause: error);
    }
  }

  @override
  Stream<String> generate(LlmRequest request) async* {
    final pieces = _session.generate(
      template.render(request.messages),
      params: LlamaSamplingParams(
        temperature: request.config.temperature,
        topP: request.config.topP,
        maxTokens: request.config.maxTokens,
        seed: request.config.seed,
      ),
    );
    try {
      await for (final piece in pieces) {
        yield piece;
      }
    } on LlamaException catch (error) {
      throw LlmEngineException(error.message, cause: error);
    }
  }

  @override
  Future<void> dispose() => _session.dispose();
}
