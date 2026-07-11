import 'dart:async';

import 'package:nubank_shortener/essenseos/llm/llm_engine.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';

/// Picks the scripted completion for a given request.
typedef ScriptResolver = String Function(LlmRequest request);

/// An [LlmEngine] that replays scripted answers with simulated streaming.
///
/// Lets essenseOS run end to end — including the GenUI pipeline — on
/// machines without a GGUF model, and keeps tests deterministic.
class ScriptedLlmEngine implements LlmEngine {
  ScriptedLlmEngine({
    required ScriptResolver resolver,
    this.chunkSize = 24,
    this.chunkDelay = Duration.zero,
  }) : _resolver = resolver;

  final ScriptResolver _resolver;

  /// How many characters each streamed piece carries.
  final int chunkSize;

  /// Pause between pieces, to mimic token-by-token generation.
  final Duration chunkDelay;

  var _loaded = false;
  var _disposed = false;

  @override
  bool get isLoaded => _loaded;

  @override
  Future<void> load() async {
    if (_disposed) {
      throw const LlmEngineException('Engine already disposed');
    }
    _loaded = true;
  }

  @override
  Stream<String> generate(LlmRequest request) async* {
    if (!_loaded || _disposed) {
      throw const LlmEngineException('Engine is not loaded');
    }
    final completion = _resolver(request);
    for (var i = 0; i < completion.length; i += chunkSize) {
      final end = (i + chunkSize > completion.length)
          ? completion.length
          : i + chunkSize;
      if (chunkDelay > Duration.zero) {
        await Future<void>.delayed(chunkDelay);
      }
      yield completion.substring(i, end);
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _loaded = false;
  }
}
