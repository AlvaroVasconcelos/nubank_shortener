import 'dart:convert';

import 'package:nubank_shortener/essenseos/genui/genui_document.dart';

/// Turns raw model output into a [GenUiDocument].
///
/// Local models rarely emit *only* JSON — they wrap it in prose or code
/// fences. The parser therefore extracts the first JSON object it can
/// find before decoding, so the pipeline tolerates chatty completions.
class GenUiParser {
  const GenUiParser();

  /// Parses [rawOutput], throwing [GenUiParseException] when no valid
  /// GenUI JSON object can be extracted.
  GenUiDocument parse(String rawOutput) {
    final json = extractJsonObject(rawOutput);
    if (json == null) {
      throw const GenUiParseException(
        'no JSON object found in the model output',
      );
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException catch (error) {
      throw GenUiParseException('invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const GenUiParseException('top-level JSON is not an object');
    }
    return GenUiDocument.fromJson(decoded);
  }

  /// Extracts the first complete JSON object from [text], preferring a
  /// ```json fenced block when present. Returns null when none exists.
  static String? extractJsonObject(String text) {
    final fence = RegExp(r'```(?:json)?\s*\n([\s\S]*?)```').firstMatch(text);
    final source = fence?.group(1) ?? text;

    final start = source.indexOf('{');
    if (start < 0) return null;

    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var i = start; i < source.length; i++) {
      final char = source[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (char == r'\') {
          escaped = true;
        } else if (char == '"') {
          inString = false;
        }
        continue;
      }
      switch (char) {
        case '"':
          inString = true;
        case '{':
          depth++;
        case '}':
          depth--;
          if (depth == 0) return source.substring(start, i + 1);
      }
    }
    return null;
  }
}
