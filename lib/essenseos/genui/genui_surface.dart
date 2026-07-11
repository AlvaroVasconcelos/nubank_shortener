import 'package:flutter/material.dart';
import 'package:nubank_shortener/essenseos/genui/genui_document.dart';

/// Callback invoked when the user interacts with generated UI.
typedef GenUiActionHandler = void Function(GenUiAction action);

/// Renders a [GenUiDocument] as real Flutter widgets.
///
/// The component vocabulary is intentionally small and forgiving:
/// unknown component types render as a visible placeholder instead of
/// crashing, because the source of these trees is a language model.
/// Input state (text fields, switches) lives here, keyed by component
/// `id`, and is attached to every dispatched [GenUiAction].
class GenUiSurface extends StatefulWidget {
  const GenUiSurface({
    required this.document,
    required this.onAction,
    super.key,
  });

  final GenUiDocument document;
  final GenUiActionHandler onAction;

  @override
  State<GenUiSurface> createState() => _GenUiSurfaceState();
}

class _GenUiSurfaceState extends State<GenUiSurface> {
  final _controllers = <String, TextEditingController>{};
  final _toggles = <String, bool>{};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(GenUiNode node) {
    final id = node.id ?? '_field_${identityHashCode(node)}';
    return _controllers.putIfAbsent(id, () {
      final initial = node.stringAttr('value');
      return TextEditingController(text: initial);
    });
  }

  Map<String, Object?> _collectInputs() => <String, Object?>{
    for (final entry in _controllers.entries) entry.key: entry.value.text,
    ..._toggles,
  };

  void _dispatch(GenUiAction? action) {
    if (action == null) return;
    widget.onAction(action.withInputs(_collectInputs()));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: _buildNode(context, widget.document.root),
    );
  }

  Widget _buildNode(BuildContext context, GenUiNode node) {
    switch (node.type) {
      case 'column':
      case 'list':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final child in node.children) _buildNode(context, child),
          ],
        );
      case 'row':
        return Row(
          spacing: 12,
          children: [
            for (final child in node.children)
              Flexible(child: _buildNode(context, child)),
          ],
        );
      case 'text':
        return _buildText(context, node);
      case 'icon':
        return Icon(
          _iconFor(node.stringAttr('name')),
          size: (node.attrs['size'] as num?)?.toDouble() ?? 24,
        );
      case 'button':
        return _buildButton(context, node);
      case 'textField':
        return TextField(
          controller: _controllerFor(node),
          obscureText: node.attrs['obscure'] == true,
          decoration: InputDecoration(
            labelText: node.stringAttr('label'),
            hintText: node.stringAttr('hint'),
            border: const OutlineInputBorder(),
          ),
        );
      case 'switch':
        return _buildSwitch(node);
      case 'card':
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final child in node.children) _buildNode(context, child),
              ],
            ),
          ),
        );
      case 'listTile':
        return ListTile(
          leading: node.attrs['leadingIcon'] == null
              ? null
              : Icon(_iconFor(node.stringAttr('leadingIcon'))),
          title: Text(node.stringAttr('title') ?? ''),
          subtitle: node.attrs['subtitle'] == null
              ? null
              : Text(node.stringAttr('subtitle')!),
          onTap: node.attrs['onTap'] == null
              ? null
              : () => _dispatch(GenUiAction.maybeFromSpec(node.attrs['onTap'])),
        );
      case 'spacer':
        return SizedBox(
          height: (node.attrs['height'] as num?)?.toDouble() ?? 16,
        );
      case 'progress':
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(),
          ),
        );
      default:
        return _UnknownComponent(type: node.type);
    }
  }

  Widget _buildText(BuildContext context, GenUiNode node) {
    final theme = Theme.of(context).textTheme;
    final style = switch (node.stringAttr('style')) {
      'title' => theme.headlineSmall,
      'subtitle' => theme.titleMedium,
      'caption' => theme.bodySmall,
      _ => theme.bodyMedium,
    };
    return Text(node.stringAttr('value') ?? '', style: style);
  }

  Widget _buildButton(BuildContext context, GenUiNode node) {
    final label = Text(node.stringAttr('label') ?? '');
    void onPressed() =>
        _dispatch(GenUiAction.maybeFromSpec(node.attrs['onTap']));
    if (node.stringAttr('style') == 'secondary') {
      return OutlinedButton(onPressed: onPressed, child: label);
    }
    return FilledButton(onPressed: onPressed, child: label);
  }

  Widget _buildSwitch(GenUiNode node) {
    final id = node.id ?? '_switch_${identityHashCode(node)}';
    final value = _toggles[id] ?? node.attrs['value'] == true;
    return SwitchListTile(
      title: Text(node.stringAttr('label') ?? ''),
      value: value,
      onChanged: (next) => setState(() => _toggles[id] = next),
    );
  }

  static IconData _iconFor(String? name) => switch (name) {
    'home' => Icons.home_outlined,
    'settings' => Icons.settings_outlined,
    'note' => Icons.description_outlined,
    'timer' => Icons.timer_outlined,
    'alarm' => Icons.alarm,
    'check' => Icons.check_circle_outline,
    'star' => Icons.star_outline,
    'search' => Icons.search,
    'person' => Icons.person_outline,
    'calendar' => Icons.calendar_today_outlined,
    'music' => Icons.music_note_outlined,
    'photo' => Icons.photo_outlined,
    'wifi' => Icons.wifi,
    'battery' => Icons.battery_full,
    'chat' => Icons.chat_bubble_outline,
    _ => Icons.widgets_outlined,
  };
}

class _UnknownComponent extends StatelessWidget {
  const _UnknownComponent({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.error),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'Componente desconhecido: "$type"',
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}
