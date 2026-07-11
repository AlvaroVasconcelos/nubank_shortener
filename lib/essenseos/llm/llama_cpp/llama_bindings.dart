import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

/// Error codes mirrored from `native/essense_llama/include/essense_llama.h`.
abstract final class EsLlamaStatus {
  static const ok = 0;
  static const invalidHandle = -1;
  static const tokenize = -2;
  static const promptTooLong = -3;
  static const decode = -4;
  static const bufferTooSmall = -5;
  static const notGenerating = -6;
}

/// Dart signature of `es_llama_open`.
typedef EsLlamaOpen =
    Pointer<Void> Function(
      Pointer<Utf8> modelPath,
      int nCtx,
      int nGpuLayers,
    );

/// Dart signature of `es_llama_begin`.
typedef EsLlamaBegin =
    int Function(
      Pointer<Void> handle,
      Pointer<Utf8> prompt,
      double temperature,
      double topP,
      int seed,
      int maxTokens,
    );

/// Dart signature of `es_llama_next`.
typedef EsLlamaNext =
    int Function(
      Pointer<Void> handle,
      Pointer<Uint8> buf,
      int bufSize,
    );

/// Dart signature of `es_llama_end` and `es_llama_close`.
typedef EsLlamaHandleOnly = void Function(Pointer<Void> handle);

/// Dart signature of `es_llama_last_error`.
typedef EsLlamaLastError = Pointer<Utf8> Function();

/// Raw dart:ffi bindings for the essense_llama native shim.
///
/// This class is a 1:1 mapping of the C ABI — no policy, no isolates,
/// no streams. `LlamaCppEngine` builds the friendly API on top.
class LlamaBindings {
  LlamaBindings(DynamicLibrary library)
    : open = library
          .lookupFunction<
            Pointer<Void> Function(Pointer<Utf8>, Int32, Int32),
            EsLlamaOpen
          >('es_llama_open'),
      begin = library
          .lookupFunction<
            Int32 Function(
              Pointer<Void>,
              Pointer<Utf8>,
              Float,
              Float,
              Uint32,
              Int32,
            ),
            EsLlamaBegin
          >('es_llama_begin'),
      next = library
          .lookupFunction<
            Int32 Function(Pointer<Void>, Pointer<Uint8>, Int32),
            EsLlamaNext
          >('es_llama_next'),
      end = library
          .lookupFunction<Void Function(Pointer<Void>), EsLlamaHandleOnly>(
            'es_llama_end',
          ),
      close = library
          .lookupFunction<Void Function(Pointer<Void>), EsLlamaHandleOnly>(
            'es_llama_close',
          ),
      lastError = library
          .lookupFunction<Pointer<Utf8> Function(), EsLlamaLastError>(
            'es_llama_last_error',
          );

  /// Opens the shim from [path], or from the platform-conventional
  /// library name when [path] is omitted.
  factory LlamaBindings.load({String? path}) {
    final resolved = path ?? _defaultLibraryName();
    return LlamaBindings(DynamicLibrary.open(resolved));
  }

  final EsLlamaOpen open;
  final EsLlamaBegin begin;
  final EsLlamaNext next;
  final EsLlamaHandleOnly end;
  final EsLlamaHandleOnly close;
  final EsLlamaLastError lastError;

  /// The last error message recorded by the shim on this thread.
  String describeLastError() => lastError().toDartString();

  static String _defaultLibraryName() {
    if (Platform.isWindows) return 'essense_llama.dll';
    if (Platform.isMacOS || Platform.isIOS) return 'libessense_llama.dylib';
    return 'libessense_llama.so';
  }
}
