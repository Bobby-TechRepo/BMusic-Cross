import 'package:flutter/services.dart';

enum ShortcutAction { playPause, next, previous, seekForward, seekBack, search }

final _mediaKeys = {
  LogicalKeyboardKey.mediaPlayPause: ShortcutAction.playPause,
  LogicalKeyboardKey.mediaPlay: ShortcutAction.playPause,
  LogicalKeyboardKey.mediaPause: ShortcutAction.playPause,
  LogicalKeyboardKey.mediaTrackNext: ShortcutAction.next,
  LogicalKeyboardKey.mediaTrackPrevious: ShortcutAction.previous,
};

/// The app-wide shortcut for a key press, or null. The same keys as the Android app, plus
/// the media keys while the window is focused (only with [mediaKeys]), and Cmd in place of Ctrl on a Mac.
ShortcutAction? shortcutFor(
  LogicalKeyboardKey key, {
  bool command = false,
  bool shift = false,
  bool alt = false,
  bool mediaKeys = true,
}) {
  if (_mediaKeys[key] case final action?) return mediaKeys ? action : null;
  if (alt || (command && shift)) return null;
  if (command) {
    if (key == LogicalKeyboardKey.arrowRight) return ShortcutAction.next;
    if (key == LogicalKeyboardKey.arrowLeft) return ShortcutAction.previous;
    if (key == LogicalKeyboardKey.keyF) return ShortcutAction.search;
    return null;
  }
  if (shift) {
    if (key == LogicalKeyboardKey.keyN) return ShortcutAction.next;
    if (key == LogicalKeyboardKey.keyP) return ShortcutAction.previous;
    return null;
  }
  if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.keyK) {
    return ShortcutAction.playPause;
  }
  if (key == LogicalKeyboardKey.keyL) return ShortcutAction.seekForward;
  if (key == LogicalKeyboardKey.keyJ) return ShortcutAction.seekBack;
  if (key == LogicalKeyboardKey.slash) return ShortcutAction.search;
  return null;
}
