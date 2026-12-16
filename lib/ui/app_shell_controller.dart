import 'package:flutter/foundation.dart';

import '../utils/panes.dart';
import 'pages/playlist_option.dart';

/// Every screen of the app.
sealed class AppRoute {
  const AppRoute();
}

class HomeRoute extends AppRoute {
  const HomeRoute();
}

class PlayingRoute extends AppRoute {
  const PlayingRoute();
}

class SettingsRoute extends AppRoute {
  const SettingsRoute();
}

class StatsRoute extends AppRoute {
  const StatsRoute();
}

class TagEditorRoute extends AppRoute {
  const TagEditorRoute(this.songId);
  final int songId;
}

class SearchRoute extends AppRoute {
  const SearchRoute();
}

class AlbumRoute extends AppRoute {
  const AlbumRoute(this.id);
  final int id;
}

class ArtistRoute extends AppRoute {
  const ArtistRoute(this.id);
  final int id;
}

/// A built-in playlist ([option]) or one of the user's ([id]).
class PlaylistRoute extends AppRoute {
  const PlaylistRoute.builtIn(PlaylistOption this.option) : id = null;
  const PlaylistRoute.custom(int this.id) : option = null;
  final PlaylistOption? option;
  final int? id;
}

/// Adds songs to a playlist, or to the favourites when [playlist] is null.
class AddSongsRoute extends AppRoute {
  const AddSongsRoute(this.playlist);
  final int? playlist;
}

/// One open screen. Each opening gets its own [id], so the same album can appear twice.
@immutable
class ScreenEntry {
  ScreenEntry(this.route) : id = _nextId++;
  const ScreenEntry._fixed(this.route, this.id);

  static int _nextId = 10;
  static const home = ScreenEntry._fixed(HomeRoute(), 0);
  static const player = ScreenEntry._fixed(PlayingRoute(), 1);

  final AppRoute route;
  final int id;
}

/// Navigation for both layouts: phones have one stack of screens; wide windows have a library
/// stack on the left and the player's on the right.
class AppShellController extends ChangeNotifier {
  List<ScreenEntry> _left = const [ScreenEntry.home];
  List<ScreenEntry> _right = const [ScreenEntry.player];
  bool _wide = false;
  int _libraryTab = 0;

  List<ScreenEntry> get left => _left;
  List<ScreenEntry> get right => _right;
  bool get wide => _wide;

  /// The Home tab on screen.
  int get libraryTab => _libraryTab;

  /// The open folder in the Folders tab; "" for the top.
  final folderPath = ValueNotifier<String>('');

  /// A short message shown for a few seconds.
  final message = ValueNotifier<({String text, int id})?>(null);
  int _messageId = 0;

  static bool _isRight(ScreenEntry entry) =>
      entry.route is PlayingRoute ||
      entry.route is SettingsRoute ||
      entry.route is StatsRoute ||
      entry.route is TagEditorRoute;

  set wide(bool value) {
    if (value == _wide) return;
    _wide = value;
    if (value) {
      final stacks = splitForWide(
        _left,
        home: ScreenEntry.home,
        player: ScreenEntry.player,
        isRight: _isRight,
      );
      _left = stacks.left;
      _right = stacks.right;
    } else {
      _left = mergeForPhone(_left, _right, player: ScreenEntry.player);
      _right = const [ScreenEntry.player];
    }
  }

  void open(AppRoute route) {
    final entry = route is PlayingRoute ? ScreenEntry.player : ScreenEntry(route);
    if (_wide && _isRight(entry)) {
      if (_right.last.route.runtimeType == route.runtimeType) return;
      _right = openOnRight(entry, player: ScreenEntry.player);
    } else {
      final top = _left.last.route;
      final alreadyOpen =
          top.runtimeType == route.runtimeType &&
          (route is SearchRoute ||
              route is SettingsRoute ||
              route is StatsRoute ||
              route is PlayingRoute);
      if (alreadyOpen) return;
      _left = [..._left, entry];
    }
    notifyListeners();
  }

  /// A screen left its stack: the back button, a gesture, or its own arrow.
  void removed(ScreenEntry entry) {
    if (!_left.contains(entry) && !_right.contains(entry)) return;
    if (entry.id == ScreenEntry.home.id) return;
    _left = [
      for (final other in _left)
        if (other.id != entry.id) other,
    ];
    if (_wide && entry.id == ScreenEntry.player.id) return;
    _right = [
      for (final other in _right)
        if (other.id != entry.id) other,
    ];
    if (_right.isEmpty) _right = const [ScreenEntry.player];
    notifyListeners();
  }

  /// Goes back to Home, on the chosen tab.
  void showLibraryTab(int index) {
    _left = const [ScreenEntry.home];
    _libraryTab = index;
    notifyListeners();
  }

  void tabShown(int index) {
    if (index == _libraryTab) return;
    _libraryTab = index;
    notifyListeners();
  }

  void showMessage(String text) => message.value = (text: text, id: _messageId++);

  @override
  void dispose() {
    folderPath.dispose();
    message.dispose();
    super.dispose();
  }
}
