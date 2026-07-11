/// Embedded llama.cpp for Dart & Flutter through a stable C ABI shim.
///
/// The Dart FFI bindings target `essense_llama.h` (a tiny C surface of
/// pointers and primitives) instead of `llama.h`, so upgrading llama.cpp
/// only requires recompiling the native shim — never touching Dart.
///
/// Layers:
/// - `LlamaSession`: load a GGUF once, stream completions; native work
///   runs in a dedicated isolate so callers (e.g. Flutter UIs) never
///   block.
/// - `LlamaBindings`: raw 1:1 FFI mapping, for advanced integrations.
library;

export 'src/llama_bindings.dart';
export 'src/llama_session.dart';
export 'src/llama_types.dart';
