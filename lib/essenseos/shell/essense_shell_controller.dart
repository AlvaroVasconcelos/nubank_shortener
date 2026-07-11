import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nubank_shortener/essenseos/genui/genui_document.dart';
import 'package:nubank_shortener/essenseos/genui/genui_parser.dart';
import 'package:nubank_shortener/essenseos/llm/llm_engine.dart';
import 'package:nubank_shortener/essenseos/llm/llm_message.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory.dart';
import 'package:nubank_shortener/essenseos/memory/user_memory_service.dart';
import 'package:nubank_shortener/essenseos/shell/system_prompt.dart';

/// What the shell is doing right now.
enum EssenseShellStatus {
  /// Engine not booted yet.
  idle,

  /// A generation is in flight.
  thinking,

  /// [EssenseShellController.document] holds the current screen.
  ready,

  /// The last generation failed; see the error message.
  error,
}

/// The message sent to the model when the system boots.
const _bootIntent =
    'O usuário acabou de ligar o dispositivo. Mostre a tela inicial do '
    'essenseOS com uma saudação e atalhos para o que ele pode pedir.';

/// Orchestrates the essenseOS interaction loop:
///
/// user intent → prompt → [LlmEngine] stream → [GenUiParser] →
/// [GenUiDocument] → rendered UI → user action → back to the model.
class EssenseShellController extends ChangeNotifier {
  EssenseShellController({
    required LlmEngine engine,
    GenUiParser parser = const GenUiParser(),
    UserMemoryService? memory,
    this.historyLimit = 16,
  }) : _engine = engine,
       _parser = parser,
       _memory = memory;

  final LlmEngine _engine;
  final GenUiParser _parser;
  final UserMemoryService? _memory;

  /// Maximum number of non-system messages kept in the transcript.
  final int historyLimit;

  final _history = <LlmMessage>[];

  EssenseShellStatus _status = EssenseShellStatus.idle;
  GenUiDocument? _document;
  String? _errorMessage;
  var _generation = 0;

  EssenseShellStatus get status => _status;

  /// The screen currently on display, when [status] is `ready`.
  GenUiDocument? get document => _document;

  String? get errorMessage => _errorMessage;

  /// Read-only view of the conversation (excluding the system prompt).
  List<LlmMessage> get history => List.unmodifiable(_history);

  /// The learned user profile, when personalization is enabled.
  UserMemory? get userMemory => _memory?.memory;

  /// Loads the engine, restores the learned profile, and asks the model
  /// for the boot screen. The boot intent is synthetic, so it is not
  /// recorded as a usage signal.
  Future<void> boot() async {
    await _engine.load();
    await _memory?.initialize();
    _history.add(const LlmMessage.user(_bootIntent));
    await _generate();
  }

  /// Sends a free-form user intent to the model.
  Future<void> submitIntent(String intent) async {
    final trimmed = intent.trim();
    if (trimmed.isEmpty) return;
    await _memory?.recordIntent(trimmed);
    _history.add(LlmMessage.user(trimmed));
    await _generate();
  }

  /// Forwards a GenUI interaction to the model as a structured event.
  Future<void> handleAction(GenUiAction action) async {
    await _memory?.recordAction(action.name);
    _history.add(
      LlmMessage.user(
        jsonEncode({
          'event': 'action',
          'name': action.name,
          'payload': action.payload,
          'inputs': action.inputs,
        }),
      ),
    );
    await _generate();
  }

  /// Re-runs the last request after a failure. Failed generations never
  /// append an assistant turn, so the transcript is already correct.
  Future<void> retry() => _generate();

  Future<void> _generate() async {
    final generation = ++_generation;
    _status = EssenseShellStatus.thinking;
    _errorMessage = null;
    notifyListeners();

    _trimHistory();
    final profileSection = _memory?.promptSection() ?? '';
    final request = LlmRequest(
      messages: [
        LlmMessage.system('$essenseSystemPrompt$profileSection'),
        ..._history,
      ],
    );

    final buffer = StringBuffer();
    try {
      await for (final piece in _engine.generate(request)) {
        buffer.write(piece);
      }
      if (generation != _generation) return;
      final document = _parser.parse(buffer.toString());
      _history.add(LlmMessage.assistant(buffer.toString()));
      _document = document;
      _status = EssenseShellStatus.ready;
      _maybeLearn();
    } on Object catch (error) {
      if (generation != _generation) return;
      _errorMessage = '$error';
      _status = EssenseShellStatus.error;
    }
    notifyListeners();
  }

  /// Kicks off profile distillation in the background when due. The
  /// next generated screen automatically benefits from what was learned.
  void _maybeLearn() {
    final memory = _memory;
    if (memory == null || !memory.shouldLearn) return;
    unawaited(
      memory.learn(List.of(_history)).then((changed) {
        if (changed) notifyListeners();
      }),
    );
  }

  void _trimHistory() {
    while (_history.length > historyLimit) {
      _history.removeAt(0);
    }
  }
}
