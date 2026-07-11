import 'package:meta/meta.dart';

/// Thrown when the native layer fails to load a model or generate.
class LlamaException implements Exception {
  const LlamaException(this.message);

  final String message;

  @override
  String toString() => 'LlamaException: $message';
}

/// Where the model and the native shim live, and how much hardware to
/// use. One config per `LlamaSession`.
@immutable
class LlamaConfig {
  const LlamaConfig({
    required this.modelPath,
    this.libraryPath,
    this.contextSize = 4096,
    this.gpuLayers = 0,
  });

  /// Filesystem path of the GGUF model.
  final String modelPath;

  /// Path of the `essense_llama` shared library. When null, the
  /// platform-conventional name (`libessense_llama.so` / `.dylib` /
  /// `essense_llama.dll`) is resolved by the dynamic loader.
  final String? libraryPath;

  /// Context window in tokens. 0 uses the model default.
  final int contextSize;

  /// Layers offloaded to the GPU (-1 = all, 0 = CPU only).
  final int gpuLayers;

  @override
  bool operator ==(Object other) =>
      other is LlamaConfig &&
      other.modelPath == modelPath &&
      other.libraryPath == libraryPath &&
      other.contextSize == contextSize &&
      other.gpuLayers == gpuLayers;

  @override
  int get hashCode =>
      Object.hash(modelPath, libraryPath, contextSize, gpuLayers);
}

/// Sampling parameters for a single generation.
@immutable
class LlamaSamplingParams {
  const LlamaSamplingParams({
    this.temperature = 0.7,
    this.topP = 0.95,
    this.maxTokens = 1024,
    this.seed,
  });

  /// Sampling temperature; values <= 0 select greedy decoding.
  final double temperature;

  final double topP;

  /// Upper bound of generated tokens (<= 0 means unbounded).
  final int maxTokens;

  /// Seed for reproducible sampling. Null lets llama.cpp pick a random
  /// seed per generation.
  final int? seed;

  /// llama.cpp's LLAMA_DEFAULT_SEED: asks the sampler for a random seed.
  static const randomSeed = 0xFFFFFFFF;

  @override
  bool operator ==(Object other) =>
      other is LlamaSamplingParams &&
      other.temperature == temperature &&
      other.topP == topP &&
      other.maxTokens == maxTokens &&
      other.seed == seed;

  @override
  int get hashCode => Object.hash(temperature, topP, maxTokens, seed);
}
