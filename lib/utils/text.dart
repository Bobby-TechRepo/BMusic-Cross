import 'package:diacritic/diacritic.dart';

/// Lower-case text without accents, for searching and sorting ("Beyoncé" -> "beyonce").
String foldText(String text) => removeDiacritics(text).toLowerCase();

/// The A-Z letter a text is filed under, or '#' for anything else.
String sectionLetter(String? text) {
  final trimmed = (text ?? '').trimLeft();
  if (trimmed.isEmpty) return '#';
  final base = removeDiacritics(String.fromCharCode(trimmed.runes.first));
  if (base.isEmpty) return '#';
  final upper = base[0].toUpperCase();
  final code = upper.codeUnitAt(0);
  return code >= 65 && code <= 90 ? upper : '#';
}

/// "03:07" for a position or length in milliseconds.
String formatTime(int ms) {
  final seconds = (ms < 0 ? 0 : ms) ~/ 1000;
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// "1×", "1.25×".
String speedLabel(double speed) {
  final rounded = (speed * 100).round() / 100;
  final text = rounded == rounded.roundToDouble() ? rounded.toInt().toString() : rounded.toString();
  return '$text×';
}

/// The last part of a path with either kind of slash.
String fileNameOf(String path) => path.replaceAll('\\', '/').split('/').last;
