import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:essense_llama/src/llama_bindings.dart';
import 'package:essense_llama/src/llama_types.dart';
import 'package:ffi/ffi.dart';

/// One loaded model ready to stream completions.
///
/// All native state (model weights, context, sampler) lives in a
/// dedicated worker isolate, because token generation is a blocking FFI
/// loop that must never stall the calling isolate (e.g. a Flutter UI).
/// Generated text streams back as raw bytes and is UTF-8 decoded here,
/// since a llama.cpp token piece can split a multi-byte character.
///
/// The session is chat-agnostic: it takes a fully templated prompt
/// string and returns text. Chat formatting belongs to the caller.
class LlamaSession {
  LlamaSession(this.config);

  final LlamaConfig config;

  Isolate? _isolate;
  SendPort? _commands;
  var _loaded = false;
  var _disposed = false;

  /// Whether [load] completed and the session can generate.
  bool get isLoaded => _loaded;

  /// Spawns the worker isolate and loads the model into memory.
  ///
  /// Throws [LlamaException] when the native library or the model
  /// cannot be loaded. Calling again after success is a no-op.
  Future<void> load() async {
    if (_disposed) throw const LlamaException('session already disposed');
    if (_loaded) return;

    final handshake = ReceivePort();
    _isolate = await Isolate.spawn(
      _workerMain,
      handshake.sendPort,
      debugName: 'essense-llama-worker',
    );
    _commands = await handshake.first as SendPort;
    handshake.close();

    final reply = ReceivePort();
    _commands!.send({
      'cmd': 'load',
      'modelPath': config.modelPath,
      'libraryPath': config.libraryPath,
      'contextSize': config.contextSize,
      'gpuLayers': config.gpuLayers,
      'replyTo': reply.sendPort,
    });
    final result = await reply.first as Map<Object?, Object?>;
    reply.close();
    if (result['error'] != null) {
      await dispose();
      throw LlamaException(result['error']! as String);
    }
    _loaded = true;
  }

  /// Streams the completion for [prompt], one text piece at a time.
  ///
  /// Each generation starts from a fresh context (the previous
  /// conversation state is cleared), so [prompt] must carry the whole
  /// transcript. The stream closes when the model emits an end-of-
  /// generation token or [LlamaSamplingParams.maxTokens] is reached,
  /// and emits a [LlamaException] error on native failure.
  Stream<String> generate(
    String prompt, {
    LlamaSamplingParams params = const LlamaSamplingParams(),
  }) {
    if (!_loaded || _disposed) {
      throw const LlamaException('session is not loaded');
    }

    final bytes = StreamController<List<int>>();
    final reply = ReceivePort();
    reply.listen((Object? message) {
      final map = message! as Map<Object?, Object?>;
      if (map['piece'] != null) {
        bytes.add(map['piece']! as Uint8List);
      } else if (map['error'] != null) {
        bytes
          ..addError(LlamaException(map['error']! as String))
          ..close();
        reply.close();
      } else {
        unawaited(bytes.close());
        reply.close();
      }
    });

    _commands!.send({
      'cmd': 'generate',
      'prompt': prompt,
      'temperature': params.temperature,
      'topP': params.topP,
      'seed': params.seed ?? LlamaSamplingParams.randomSeed,
      'maxTokens': params.maxTokens,
      'replyTo': reply.sendPort,
    });

    // allowMalformed: byte-fallback tokens can produce genuinely invalid
    // UTF-8 (a lone lead byte, for example); a replacement character is
    // better than killing the stream.
    return const Utf8Decoder(allowMalformed: true).bind(bytes.stream);
  }

  /// Frees the model, the native context, and the worker isolate.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _loaded = false;
    _commands?.send({'cmd': 'dispose'});
    _isolate?.kill();
    _isolate = null;
    _commands = null;
  }
}

/// Entry point of the worker isolate: owns the native handle and serves
/// load/generate/dispose commands sequentially.
Future<void> _workerMain(SendPort handshake) async {
  final commands = ReceivePort();
  handshake.send(commands.sendPort);

  LlamaBindings? bindings;
  Pointer<Void>? handle;

  await for (final Object? message in commands) {
    final command = message! as Map<Object?, Object?>;
    switch (command['cmd']) {
      case 'load':
        final replyTo = command['replyTo']! as SendPort;
        try {
          bindings = LlamaBindings.load(
            path: command['libraryPath'] as String?,
          );
          final modelPath = (command['modelPath']! as String).toNativeUtf8();
          handle = bindings.open(
            modelPath,
            command['contextSize']! as int,
            command['gpuLayers']! as int,
          );
          malloc.free(modelPath);
          if (handle == nullptr) {
            handle = null;
            replyTo.send({'error': bindings.describeLastError()});
          } else {
            replyTo.send({'ok': true});
          }
        } on Object catch (error) {
          replyTo.send({'error': 'failed to load native library: $error'});
        }

      case 'generate':
        final replyTo = command['replyTo']! as SendPort;
        if (bindings == null || handle == null) {
          replyTo.send({'error': 'model is not loaded'});
          continue;
        }
        _runGeneration(bindings, handle, command, replyTo);

      case 'dispose':
        if (bindings != null && handle != null) {
          bindings.close(handle);
          handle = null;
        }
        commands.close();
    }
  }
}

void _runGeneration(
  LlamaBindings bindings,
  Pointer<Void> handle,
  Map<Object?, Object?> command,
  SendPort replyTo,
) {
  final prompt = (command['prompt']! as String).toNativeUtf8();
  final status = bindings.begin(
    handle,
    prompt,
    command['temperature']! as double,
    command['topP']! as double,
    command['seed']! as int,
    command['maxTokens']! as int,
  );
  malloc.free(prompt);
  if (status != EsLlamaStatus.ok) {
    replyTo.send({'error': bindings.describeLastError()});
    return;
  }

  const bufferSize = 512;
  final buffer = malloc.allocate<Uint8>(bufferSize);
  try {
    while (true) {
      final written = bindings.next(handle, buffer, bufferSize);
      if (written == 0) {
        replyTo.send({'done': true});
        return;
      }
      if (written < 0) {
        replyTo.send({'error': bindings.describeLastError()});
        return;
      }
      replyTo.send({
        'piece': Uint8List.fromList(buffer.asTypedList(written)),
      });
    }
  } finally {
    bindings.end(handle);
    malloc.free(buffer);
  }
}
