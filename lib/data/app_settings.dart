import 'package:flutter/foundation.dart';

import '../playback/transitions.dart';
import 'json_store.dart';
import 'tags/replay_gain.dart';

/// A music location chosen on desktop. [bookmark] is macOS's saved permission to open it.
class MusicLocation {
  const MusicLocation(this.path, {this.bookmark});

  final String path;
  final String? bookmark;

  Map<String, dynamic> toJson() => {'path': path, 'bookmark': ?bookmark};
}

/// The user's settings, saved to a JSON file. Keys match the Android app's.
class AppSettings extends ChangeNotifier {
  AppSettings(this._store);

  static const defaultAccent = 0xFF2196F3;

  /// The [accentColor] that means "match the wallpaper" (Android 12 and later).
  static const dynamicAccent = 0;
  static const maxRecentSearches = 8;

  final JsonStore _store;

  int _accentColor = defaultAccent;
  String _language = '';
  bool _rememberLastTab = true;
  int _lastTab = 0;
  String _songSort = 'TITLE';
  bool _hideShortSongs = true;
  bool _shakeToChange = false;
  TransitionMode _transitionMode = TransitionMode.off;
  int _transitionSeconds = transitionSecondsDefault;
  bool _gaplessAlbums = true;
  ReplayGainMode _replayGainMode = ReplayGainMode.off;
  List<String> _recentSearches = const [];
  List<MusicLocation> _musicLocations = const [];

  /// ARGB accent colour.
  int get accentColor => _accentColor;
  set accentColor(int value) => _change(() => _accentColor = value);

  /// A language code, or "" to follow the system.
  String get language => _language;
  set language(String value) => _change(() => _language = value);

  bool get rememberLastTab => _rememberLastTab;
  set rememberLastTab(bool value) => _change(() => _rememberLastTab = value);

  int get lastTab => _lastTab;
  set lastTab(int value) {
    if (value != _lastTab) _change(() => _lastTab = value);
  }

  String get songSort => _songSort;
  set songSort(String value) => _change(() => _songSort = value);

  bool get hideShortSongs => _hideShortSongs;
  set hideShortSongs(bool value) => _change(() => _hideShortSongs = value);

  /// Android: shake the phone to skip to the next song.
  bool get shakeToChange => _shakeToChange;
  set shakeToChange(bool value) => _change(() => _shakeToChange = value);

  TransitionMode get transitionMode => _transitionMode;
  set transitionMode(TransitionMode value) => _change(() => _transitionMode = value);

  /// Length of the fade-out or crossfade.
  int get transitionSeconds => _transitionSeconds;
  set transitionSeconds(int value) =>
      _change(() => _transitionSeconds = value.clamp(transitionSecondsMin, transitionSecondsMax));

  /// With crossfade on, album tracks played in order still run straight into each other.
  bool get gaplessAlbums => _gaplessAlbums;
  set gaplessAlbums(bool value) => _change(() => _gaplessAlbums = value);

  ReplayGainMode get replayGainMode => _replayGainMode;
  set replayGainMode(ReplayGainMode value) => _change(() => _replayGainMode = value);

  List<String> get recentSearches => _recentSearches;

  /// Music folders added on desktop, besides the system Music folder.
  List<MusicLocation> get musicLocations => _musicLocations;
  set musicLocations(List<MusicLocation> value) =>
      _change(() => _musicLocations = List.unmodifiable(value));

  Future<void> load() async {
    final json = await _store.read();
    if (json == null) return;
    T get<T>(String key, T fallback) => json[key] is T ? json[key] as T : fallback;
    _accentColor = get('accentColor', defaultAccent);
    _language = get('language', '');
    _rememberLastTab = get('rememberLastTab', true);
    _lastTab = get('lastTab', 0);
    _songSort = get('songSort', 'TITLE');
    _hideShortSongs = get('hideShortSongs', true);
    _shakeToChange = get('shakeToChange', false);
    _transitionMode = TransitionMode.fromId(get('transitionMode', ''));
    _transitionSeconds = get(
      'transitionSeconds',
      transitionSecondsDefault,
    ).clamp(transitionSecondsMin, transitionSecondsMax);
    _gaplessAlbums = get('gaplessAlbums', true);
    _replayGainMode = ReplayGainMode.fromId(get('replayGainMode', ''));
    _recentSearches = get<List<dynamic>>('recentSearches', const []).whereType<String>().toList();
    _musicLocations = [
      for (final item in get<List<dynamic>>('musicLocations', const []))
        if (item case {'path': final String path})
          MusicLocation(path, bookmark: item['bookmark'] as String?),
    ];
    notifyListeners();
  }

  /// Puts [query] first in the search history, without duplicates.
  void addRecentSearch(String query) {
    final text = query.trim();
    if (text.length < 2) return;
    final rest = _recentSearches.where((old) => old.toLowerCase() != text.toLowerCase());
    _change(() => _recentSearches = [text, ...rest].take(maxRecentSearches).toList());
  }

  void removeRecentSearch(String query) =>
      _change(() => _recentSearches = _recentSearches.where((old) => old != query).toList());

  void clearRecentSearches() => _change(() => _recentSearches = const []);

  void _change(VoidCallback update) {
    update();
    notifyListeners();
    _store.write({
      'accentColor': _accentColor,
      'language': _language,
      'rememberLastTab': _rememberLastTab,
      'lastTab': _lastTab,
      'songSort': _songSort,
      'hideShortSongs': _hideShortSongs,
      'shakeToChange': _shakeToChange,
      'transitionMode': _transitionMode.id,
      'transitionSeconds': _transitionSeconds,
      'gaplessAlbums': _gaplessAlbums,
      'replayGainMode': _replayGainMode.id,
      'recentSearches': _recentSearches,
      'musicLocations': [for (final location in _musicLocations) location.toJson()],
    });
  }
}
