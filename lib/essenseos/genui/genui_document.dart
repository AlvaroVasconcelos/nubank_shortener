import 'package:equatable/equatable.dart';

/// Thrown when the model output cannot be turned into a [GenUiDocument].
class GenUiParseException implements Exception {
  const GenUiParseException(this.message);

  final String message;

  @override
  String toString() => 'GenUiParseException: $message';
}

/// An interaction the user performed on generated UI (e.g. tapping a
/// button). Flows from the renderer back to the shell, which forwards it
/// to the model as the next turn.
class GenUiAction extends Equatable {
  const GenUiAction({
    required this.name,
    this.payload = const <String, Object?>{},
    this.inputs = const <String, Object?>{},
  });

  /// Semantic identifier chosen by the model (e.g. `create_note`).
  final String name;

  /// Static payload the model attached to the component.
  final Map<String, Object?> payload;

  /// Current values of the input components on screen, keyed by their
  /// `id`, collected by the renderer at dispatch time.
  final Map<String, Object?> inputs;

  /// Parses the `onTap`-style value of a component, which is either a
  /// plain action name or `{"action": name, "payload": {...}}`.
  static GenUiAction? maybeFromSpec(Object? spec) {
    if (spec == null) return null;
    if (spec is String) {
      return spec.isEmpty ? null : GenUiAction(name: spec);
    }
    if (spec is Map) {
      final name = spec['action'] ?? spec['name'];
      if (name is! String || name.isEmpty) return null;
      final payload = spec['payload'];
      return GenUiAction(
        name: name,
        payload: payload is Map
            ? Map<String, Object?>.from(payload)
            : const <String, Object?>{},
      );
    }
    return null;
  }

  /// This action with the renderer-collected [inputs] attached.
  GenUiAction withInputs(Map<String, Object?> inputs) =>
      GenUiAction(name: name, payload: payload, inputs: inputs);

  @override
  List<Object?> get props => [name, payload, inputs];
}

/// One component in the generated UI tree.
class GenUiNode extends Equatable {
  const GenUiNode({
    required this.type,
    this.attrs = const <String, Object?>{},
    this.children = const <GenUiNode>[],
  });

  /// Builds a node (and its subtree) from decoded JSON.
  factory GenUiNode.fromJson(Map<String, Object?> json) {
    final type = json['type'];
    if (type is! String || type.isEmpty) {
      throw const GenUiParseException('component is missing a "type"');
    }
    final rawChildren = json['children'];
    final children = <GenUiNode>[
      if (rawChildren is List)
        for (final child in rawChildren)
          if (child is Map<String, Object?>) GenUiNode.fromJson(child),
    ];
    final attrs = Map<String, Object?>.from(json)
      ..remove('type')
      ..remove('children');
    return GenUiNode(type: type, attrs: attrs, children: children);
  }

  /// Component kind (`text`, `button`, `column`, ...).
  final String type;

  /// Every attribute except `type` and `children`.
  final Map<String, Object?> attrs;

  final List<GenUiNode> children;

  /// Identifier used to key input state, when present.
  String? get id => attrs['id'] as String?;

  /// Reads a string attribute, tolerating other JSON scalar types.
  String? stringAttr(String key) {
    final value = attrs[key];
    if (value == null) return null;
    return value is String ? value : '$value';
  }

  @override
  List<Object?> get props => [type, attrs, children];
}

/// A full generated screen: optional title plus the component tree.
class GenUiDocument extends Equatable {
  const GenUiDocument({required this.root, this.title});

  /// Builds a document from decoded JSON. Accepts both the canonical
  /// `{"type": "screen", "title": ..., "root": {...}}` envelope and a
  /// bare component used directly as the root.
  factory GenUiDocument.fromJson(Map<String, Object?> json) {
    if (json['type'] == 'screen') {
      final root = json['root'];
      if (root is! Map<String, Object?>) {
        throw const GenUiParseException('screen is missing its "root"');
      }
      return GenUiDocument(
        root: GenUiNode.fromJson(root),
        title: json['title'] as String?,
      );
    }
    return GenUiDocument(root: GenUiNode.fromJson(json));
  }

  final GenUiNode root;
  final String? title;

  @override
  List<Object?> get props => [root, title];
}
