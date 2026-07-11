import 'package:essense_llama/essense_llama.dart';
import 'package:flutter/material.dart';
import 'package:nubank_shortener/essenseos/demo/demo_scripts.dart';
import 'package:nubank_shortener/essenseos/llm/llama_cpp/llama_cpp_engine.dart';
import 'package:nubank_shortener/essenseos/llm/llm_engine.dart';
import 'package:nubank_shortener/essenseos/llm/scripted_llm_engine.dart';
import 'package:nubank_shortener/essenseos/memory/memory_learner.dart';
import 'package:nubank_shortener/essenseos/memory/memory_store.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory_service.dart';
import 'package:nubank_shortener/essenseos/shell/essense_home_page.dart';
import 'package:nubank_shortener/essenseos/shell/essense_shell_controller.dart';

/// Path of a GGUF model, injected at build time:
///
/// ```sh
/// flutter run -t lib/main_essenseos.dart \
///   --dart-define=ESSENSE_MODEL=/models/qwen2.5-1.5b-instruct-q4_k_m.gguf \
///   --dart-define=ESSENSE_LLAMA_LIB=/path/to/libessense_llama.so
/// ```
///
/// When empty, the demo runs on [ScriptedLlmEngine] — same pipeline,
/// scripted answers — so no model download is needed.
const _modelPath = String.fromEnvironment('ESSENSE_MODEL');
const _libraryPath = String.fromEnvironment('ESSENSE_LLAMA_LIB');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(EssenseApp(engine: _buildEngine()));
}

LlmEngine _buildEngine() {
  if (_modelPath.isEmpty) {
    return ScriptedLlmEngine(
      resolver: demoScriptResolver,
      chunkDelay: const Duration(milliseconds: 8),
    );
  }
  return LlamaCppEngine(
    config: LlamaConfig(
      modelPath: _modelPath,
      libraryPath: _libraryPath.isEmpty ? null : _libraryPath,
    ),
  );
}

/// Root widget of the essenseOS shell.
class EssenseApp extends StatefulWidget {
  const EssenseApp({required this.engine, super.key});

  final LlmEngine engine;

  @override
  State<EssenseApp> createState() => _EssenseAppState();
}

class _EssenseAppState extends State<EssenseApp> {
  late final _controller = EssenseShellController(
    engine: widget.engine,
    memory: UserMemoryService(
      store: const SharedPreferencesMemoryStore(),
      learner: LlmMemoryLearner(engine: widget.engine),
    ),
  );

  @override
  void dispose() {
    widget.engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'essenseOS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF6750A4),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: EssenseHomePage(controller: _controller),
    );
  }
}
