import 'package:flutter/material.dart';
import 'package:nubank_shortener/essenseos/genui/genui_surface.dart';
import 'package:nubank_shortener/essenseos/shell/essense_shell_controller.dart';

/// The essenseOS "desktop": a surface fully drawn by the model plus a
/// persistent command bar where the user types intents.
class EssenseHomePage extends StatefulWidget {
  const EssenseHomePage({required this.controller, super.key});

  final EssenseShellController controller;

  @override
  State<EssenseHomePage> createState() => _EssenseHomePageState();
}

class _EssenseHomePageState extends State<EssenseHomePage> {
  final _intentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controller.boot();
  }

  @override
  void dispose() {
    _intentController.dispose();
    super.dispose();
  }

  void _submit() {
    final intent = _intentController.text;
    _intentController.clear();
    widget.controller.submitIntent(intent);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        return Scaffold(
          appBar: AppBar(
            title: Text(controller.document?.title ?? 'essenseOS'),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(child: _buildBody(controller)),
                _CommandBar(
                  controller: _intentController,
                  enabled: controller.status != EssenseShellStatus.thinking,
                  onSubmit: _submit,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(EssenseShellController controller) {
    switch (controller.status) {
      case EssenseShellStatus.idle:
      case EssenseShellStatus.thinking:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              CircularProgressIndicator(),
              Text('gerando interface…'),
            ],
          ),
        );
      case EssenseShellStatus.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 16,
              children: [
                const Icon(Icons.error_outline, size: 48),
                Text(
                  controller.errorMessage ?? 'algo deu errado',
                  textAlign: TextAlign.center,
                ),
                FilledButton(
                  onPressed: controller.retry,
                  child: const Text('Tentar de novo'),
                ),
              ],
            ),
          ),
        );
      case EssenseShellStatus.ready:
        return GenUiSurface(
          document: controller.document!,
          onAction: controller.handleAction,
        );
    }
  }
}

class _CommandBar extends StatelessWidget {
  const _CommandBar({
    required this.controller,
    required this.enabled,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: enabled,
                onSubmitted: (_) => onSubmit(),
                decoration: const InputDecoration(
                  hintText: 'O que você quer fazer?',
                  border: InputBorder.none,
                ),
              ),
            ),
            IconButton.filled(
              onPressed: enabled ? onSubmit : null,
              icon: const Icon(Icons.arrow_upward),
            ),
          ],
        ),
      ),
    );
  }
}
