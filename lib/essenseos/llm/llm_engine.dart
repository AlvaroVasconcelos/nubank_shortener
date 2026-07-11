import 'package:nubank_shortener/essenseos/llm/llm_message.dart';

/// Thrown when an [LlmEngine] fails to load or generate.
class LlmEngineException implements Exception {
  const LlmEngineException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() =>
      'LlmEngineException: $message${cause == null ? '' : ' ($cause)'}';
}

/// A local text-generation engine.
///
/// This is the seam between essenseOS and whatever produces tokens:
/// a llama.cpp model loaded in-process, a scripted fake for tests and
/// demos, or any future backend. The shell only ever talks to this
/// interface.
abstract class LlmEngine {
  /// Whether [load] completed successfully and the engine can generate.
  bool get isLoaded;

  /// Prepares the engine (e.g. loads model weights into memory).
  ///
  /// Must be called before [generate]. Calling it again after a
  /// successful load is a no-op.
  Future<void> load();

  /// Streams the completion for [request], one text piece at a time.
  ///
  /// Pieces are raw UTF-8 text fragments; concatenating every emitted
  /// piece yields the full completion. The stream closes when the model
  /// finishes and emits an [LlmEngineException] error on failure.
  Stream<String> generate(LlmRequest request);

  /// Releases every resource held by the engine.
  ///
  /// After disposal the engine cannot be reused.
  Future<void> dispose();
}
