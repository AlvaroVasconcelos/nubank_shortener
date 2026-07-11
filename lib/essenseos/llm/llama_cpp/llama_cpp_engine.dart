import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:ffi/ffi.dart';
import 'package:nubank_shortener/essenseos/llm/llama_cpp/llama_bindings.dart';
import 'package:nubank_shortener/essenseos/llm/llm_engine.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/llm/prompt_template.dart';

/// Where the model and native shim live and how much hardware to use.
class LlamaCppConfig extends Equatable {
  const LlamaCppConfig({
    required this.modelPath,
    this.libraryPath,
    this.contextSize = 4096,
    this.gpuLayers = 0,
  });

  /// Filesystem path of the GGUF model.
  final String modelPath;

  /// Path of `libessense_llama` (defaults to the platform library name,
  /// resolved by the dynamic loader).
  final String? libraryPath;

  /// Context window in tokens. 0 uses the model default.
  final int contextSize;

  /// Layers offloaded to the GPU (-1 = all, 0 = CPU only).
  final int gpuLayers;

  @override
  List<Object?> get props => [modelPath, libraryPath, contextSize, gpuLayers];
}

/// [LlmEngine] backed by llama.cpp running in-process.
///
/// All native state (model weights, context, sampler) lives in a
/// dedicated worker isolate so that token generation — a blocking FFI
/// loop — never janks the UI isolate. Text streams back as raw bytes
/// and is UTF-8 decoded here, because llama.cpp token pieces can split
/// a multi-byte character across two tokens.
class LlamaCppEngine implements LlmEngine {
  LlamaCppEngine({
    required this.config,
    this.template = const ChatMlTemplate(),
  });

  final LlamaCppConfig config;

  /// Chat markup understood by the loaded model.
  final PromptTemplate template;

  Isolate? _isolate;
  SendPort? _commands;
  var _loaded = false;
  var _disposed = false;

  @override
  bool get isLoaded => _loaded;

  @override
  Future<void> load() async {
    if (_disposed) throw const LlmEngineException('Engine already disposed');
    if (_loaded) return;

    final handshake = ReceivePort();
    _isolate = await Isolate.spawn(
      _workerMain,
      handshake.sendPort,
      debugName: 'essenseos-llama-worker',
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
      throw LlmEngineException(result['error']! as String);
    }
    _loaded = true;
  }

  @override
  Stream<String> generate(LlmRequest request) {
    if (!_loaded || _disposed) {
      throw const LlmEngineException('Engine is not loaded');
    }

    final bytes = StreamController<List<int>>();
    final reply = ReceivePort();
    reply.listen((Object? message) {
      final map = message! as Map<Object?, Object?>;
      if (map['piece'] != null) {
        bytes.add(map['piece']! as Uint8List);
      } else if (map['error'] != null) {
        bytes
          ..addError(LlmEngineException(map['error']! as String))
          ..close();
        reply.close();
      } else {
        unawaited(bytes.close());
        reply.close();
      }
    });

    _commands!.send({
      'cmd': 'generate',
      'prompt': template.render(request.messages),
      'temperature': request.config.temperature,
      'topP': request.config.topP,
      'seed': request.config.seed ?? DateTime.now().millisecondsSinceEpoch,
      'maxTokens': request.config.maxTokens,
      'replyTo': reply.sendPort,
    });

    return utf8.decoder.bind(bytes.stream);
  }

  @override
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
