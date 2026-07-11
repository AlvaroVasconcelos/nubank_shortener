import 'dart:io';

import 'package:essense_llama/essense_llama.dart';

/// Minimal CLI: streams a completion to stdout.
///
/// ```sh
/// dart example/main.dart <model.gguf> <libessense_llama.so> "prompt"
/// ```
Future<void> main(List<String> args) async {
  if (args.length < 3) {
    stderr.writeln(
      'usage: dart example/main.dart <model.gguf> <lib> "<prompt>"',
    );
    exitCode = 64;
    return;
  }

  final session = LlamaSession(
    LlamaConfig(modelPath: args[0], libraryPath: args[1]),
  );
  await session.load();
  try {
    await for (final piece in session.generate(args[2])) {
      stdout.write(piece);
    }
    stdout.writeln();
  } finally {
    await session.dispose();
  }
}
