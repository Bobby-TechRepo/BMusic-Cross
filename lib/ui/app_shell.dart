import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_services.dart';
import '../l10n/l10n.dart';
import '../platform/android_bridge.dart';
import '../utils/shortcuts.dart';
import 'app_shell_controller.dart';
import 'components/design_kit.dart';
import 'pages/home_tab.dart';
import 'screens/add_songs_screen.dart';
import 'screens/album_artist_screens.dart';
import 'screens/home_screen.dart';
import 'screens/playing_screen.dart';
import 'screens/playlist_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/tag_editor_screen.dart';
import 'theme/app_icons.dart';
import 'theme/theme.dart';

/// Windows at least this wide show the library and the player side by side.
const wideLayoutWidth = 840.0;

/// The frame around every screen: picks the phone or wide layout, handles keyboard shortcuts
/// and the back button, and shows messages and full-page states such as "allow access".
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  static AppShellController of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_ShellScope>()!.controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _ShellScope extends InheritedWidget {
  const _ShellScope({required this.controller, required super.child});

  final AppShellController controller;

  @override
  bool updateShouldNotify(_ShellScope oldWidget) => false;
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  late final AppServices _services = AppScope.of(context);
  final _shell = AppShellController();
  final _focus = FocusNode(canRequestFocus: false, skipTraversal: true);
  final _leftNavigator = GlobalKey<NavigatorState>();
  final _rightNavigator = GlobalKey<NavigatorState>();
  late final StreamSubscription<String?> _errors;

  @override
  void initState() {
    super.initState();
    final settings = _services.settings;
    final tab = settings.lastTab;
    if (settings.rememberLastTab && tab >= 0 && tab < HomeTab.values.length) {
      _shell.tabShown(tab);
    }
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
    _errors = _services.player.errors.listen((title) {
      if (!mounted) return;
      final l10n = L10n.of(context);
      _shell.showMessage(
        title == null || title.isEmpty ? l10n.errorCannotPlayGeneric : l10n.errorCannotPlay(title),
      );
    });
    _services.android?.showPlayer.addListener(_showPlayer);
    unawaited(_services.library.start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    _services.android?.showPlayer.removeListener(_showPlayer);
    _errors.cancel();
    _focus.dispose();
    _shell.dispose();
    super.dispose();
  }

  /// A music file was opened from another app.
  void _showPlayer() => _shell.open(const PlayingRoute());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_services.library.recheckPermission());
      unawaited(_services.android?.refreshWallpaper());
    }
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      unawaited(_services.player.flush());
    }
  }

  @override
  Future<AppExitResponse> didRequestAppExit() async {
    await _services.player.flush();
    return AppExitResponse.exit;
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final keyboard = HardwareKeyboard.instance;
    final command = Platform.isMacOS ? keyboard.isMetaPressed : keyboard.isControlPressed;
    // Once a screen closes, nothing in the shell may have the focus; Escape still goes back.
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        !_focus.hasFocus &&
        ModalRoute.of(context)?.isCurrent != false) {
      unawaited(_closeScreen());
      return true;
    }
    final action = shortcutFor(
      event.logicalKey,
      command: command,
      shift: keyboard.isShiftPressed,
      alt: keyboard.isAltPressed,
      // The system sends these to the media session; taking them here too would act twice.
      mediaKeys: _services.mediaSession == null,
    );
    if (action == null) return false;
    // Letters and Space belong to a text field while one is being typed in.
    final typing =
        FocusManager.instance.primaryFocus?.context?.findAncestorStateOfType<EditableTextState>() !=
        null;
    if (typing && !(command && action == ShortcutAction.search)) return false;
    // A dialog or sheet is open: leave the keys to it.
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    final player = _services.player;
    switch (action) {
      case ShortcutAction.playPause:
        player.togglePlayPause();
      case ShortcutAction.next:
        player.next();
      case ShortcutAction.previous:
        player.previous();
      case ShortcutAction.seekForward:
        player.forward();
      case ShortcutAction.seekBack:
        player.rewind();
      case ShortcutAction.search:
        _shell.open(const SearchRoute());
    }
    return true;
  }

  /// Closes the front screen, the player's side first. False at the library's front page.
  Future<bool> _closeScreen() async {
    if (_shell.wide && (await _rightNavigator.currentState?.maybePop() ?? false)) return true;
    return await _leftNavigator.currentState?.maybePop() ?? false;
  }

  Future<void> _onBack() async {
    // At the library's front page: leave the app. The music keeps playing.
    if (!await _closeScreen()) await SystemNavigator.pop();
  }

  Widget _screen(AppRoute route, {required bool right}) => switch (route) {
    HomeRoute() => const HomeScreen(),
    PlayingRoute() => PlayingScreen(persistent: right),
    SettingsRoute() => const SettingsScreen(),
    StatsRoute() => const StatsScreen(),
    TagEditorRoute(:final songId) => TagEditorScreen(songId: songId),
    SearchRoute() => const SearchScreen(),
    AlbumRoute(:final id) => AlbumScreen(id: id),
    ArtistRoute(:final id) => ArtistScreen(id: id),
    PlaylistRoute() => PlaylistScreen(route: route),
    AddSongsRoute(:final playlist) => AddSongsScreen(playlist: playlist),
  };

  Widget _navigator(GlobalKey<NavigatorState> key, List<ScreenEntry> stack, {bool right = false}) =>
      ClipRect(
        child: Navigator(
          key: key,
          pages: [
            for (final entry in stack)
              MaterialPage<void>(
                key: ValueKey(entry.id),
                arguments: entry,
                child: _screen(entry.route, right: right),
              ),
          ],
          onDidRemovePage: (page) => _shell.removed(page.arguments! as ScreenEntry),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return _ShellScope(
      controller: _shell,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_onBack());
        },
        // Escape goes back, for keyboards. Open menus and sheets see the key first.
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () => unawaited(_closeScreen()),
          },
          child: Focus(
            focusNode: _focus,
            child: Stack(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    _shell.wide = constraints.maxWidth >= wideLayoutWidth;
                    return ListenableBuilder(
                      listenable: _shell,
                      builder: (context, _) => _shell.wide
                          ? _wideLayout(context, constraints.maxWidth)
                          : _navigator(_leftNavigator, _shell.left),
                    );
                  },
                ),
                ListenableBuilder(
                  listenable: _services.library,
                  builder: (context, _) => _overlay(context) ?? const SizedBox.shrink(),
                ),
                _Message(_shell),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _wideLayout(BuildContext context, double width) => Material(
    color: context.colors.surface,
    child: Row(
      children: [
        LibraryRail(
          selected: _shell.libraryTab,
          onSelect: _shell.showLibraryTab,
          onSearch: () => _shell.open(const SearchRoute()),
        ),
        SizedBox(
          width: (width * 0.34).clamp(360, 420),
          child: _navigator(_leftNavigator, _shell.left),
        ),
        const VerticalDivider(width: 1),
        Expanded(child: _navigator(_rightNavigator, _shell.right, right: true)),
      ],
    ),
  );

  /// A full-page state that covers the app, or null when everything is fine.
  Widget? _overlay(BuildContext context) {
    final l10n = L10n.of(context);
    final library = _services.library;
    if (library.permissionDenied) {
      return StatusScreen(
        title: l10n.permissionTitle,
        body: l10n.permissionBody,
        icon: AppIcons.arcticonsFolderMusic,
        primaryLabel: l10n.permissionGrant,
        onPrimary: () => unawaited(library.start()),
        // After "Don't ask again" the dialog no longer appears; the system settings always work.
        secondaryLabel: l10n.openSettings,
        onSecondary: () => unawaited(AndroidBridge.openAppSettings()),
      );
    }
    if (library.failed) {
      return StatusScreen(
        title: l10n.errorTitle,
        body: l10n.errorUnexpected,
        icon: AppIcons.marketeqCaution,
        primaryLabel: l10n.retry,
        onPrimary: () => unawaited(library.reload()),
      );
    }
    if (library.loaded) return null;
    final scanned = library.scanProgress;
    return Material(
      color: context.colors.surface,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 24,
            children: [
              Text(
                l10n.appName,
                style: context.text.headlineLarge?.copyWith(
                  color: context.colors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const CircularProgressIndicator(),
            ],
          ),
          Positioned(
            bottom: 48,
            child: Text(
              scanned == null ? l10n.fetchingSongs : l10n.libraryScanning(scanned),
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// A short message near the bottom that goes away by itself.
class _Message extends StatefulWidget {
  const _Message(this.shell);

  final AppShellController shell;

  @override
  State<_Message> createState() => _MessageState();
}

class _MessageState extends State<_Message> {
  Timer? _timer;
  String _text = '';
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    widget.shell.message.addListener(_show);
  }

  @override
  void dispose() {
    widget.shell.message.removeListener(_show);
    _timer?.cancel();
    super.dispose();
  }

  void _show() {
    final message = widget.shell.message.value;
    if (message == null) return;
    setState(() {
      _text = message.text;
      _visible = true;
    });
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 4), () => setState(() => _visible = false));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Positioned(
      left: 16,
      right: 16,
      // Clear of the mini player in the phone layout.
      bottom: MediaQuery.paddingOf(context).bottom + (widget.shell.wide ? 24 : 96),
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _visible ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Semantics(
                liveRegion: true,
                child: Material(
                  color: c.inverseSurface,
                  elevation: 6,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Text(
                      _text,
                      style: context.text.bodyMedium?.copyWith(color: c.onInverseSurface),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
