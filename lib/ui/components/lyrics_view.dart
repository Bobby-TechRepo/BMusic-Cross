import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/lyrics/lyrics.dart';
import '../../data/lyrics/lyrics_repository.dart';
import '../../data/models/song.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';

/// Lyrics of the playing song. Timed lyrics follow the music, and a tap on a line jumps there.
/// Always on a dark background.
class LyricsView extends StatefulWidget {
  const LyricsView({super.key});

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  late final AppServices _services = AppScope.of(context);
  Song? _song;
  LyricsResult? _result;
  bool _listening = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_listening) return;
    _listening = true;
    _services.player.addListener(_songChanged);
    _services.library.addListener(_reload); // New tags may bring other lyrics.
    _song = _services.player.current;
    _reload();
  }

  @override
  void dispose() {
    _services.player.removeListener(_songChanged);
    _services.library.removeListener(_reload);
    super.dispose();
  }

  void _songChanged() {
    final song = _services.player.current;
    if (song?.id == _song?.id) return;
    setState(() {
      _song = song;
      _result = null;
    });
    _reload();
  }

  Future<void> _reload() async {
    final song = _song;
    if (song == null) return;
    final result = await _services.lyrics.load(song);
    if (mounted && _song?.id == song.id) setState(() => _result = result);
  }

  Future<void> _import() async {
    final song = _song;
    if (song == null) return;
    final shell = AppShell.of(context);
    final l10n = L10n.of(context);
    var done = false;
    try {
      // Android knows no file type for .lrc, so let it offer everything.
      final onAndroid = defaultTargetPlatform == TargetPlatform.android;
      final file = await FilePicker.pickFile(
        dialogTitle: l10n.lyricsImport,
        type: onAndroid ? FileType.any : FileType.custom,
        allowedExtensions: onAndroid ? null : const ['lrc', 'txt'],
      );
      if (file == null) return;
      if ((await file.length() ?? 0) <= LyricsRepository.maxFileBytes) {
        final text = decodeLyrics(await file.xFile.readAsBytes());
        done = await _services.lyrics.import(song, text);
      }
    } catch (error) {
      debugPrint('Could not import lyrics: $error');
    }
    if (!done) return shell.showMessage(l10n.lyricsImportFailed);
    await _reload();
  }

  Future<void> _remove() async {
    final song = _song;
    if (song == null) return;
    await _services.lyrics.removeImported(song);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final result = _result;
    if (_song == null) return Center(child: _title(l10n.lyricsNothingPlaying));
    if (result == null) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    final button = TextButton.styleFrom(foregroundColor: Colors.white);
    return switch (result.lyrics) {
      null => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            spacing: 12,
            children: [
              _title(l10n.lyricsNone),
              Text(
                l10n.lyricsNoneHint,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              ),
              OutlinedButton(
                onPressed: _import,
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                child: Text(l10n.lyricsImport),
              ),
            ],
          ),
        ),
      ),
      final lyrics => Column(
        children: [
          Expanded(
            child: switch (lyrics) {
              SyncedLyrics() => _SyncedLyrics(
                key: ValueKey(_song!.id),
                lyrics: lyrics,
                services: _services,
              ),
              PlainLyrics(:final text) => SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.55),
                  ),
                ),
              ),
            },
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: _import,
                style: button,
                child: Text(result.imported ? l10n.lyricsReplace : l10n.lyricsImport),
              ),
              if (result.imported)
                TextButton(
                  onPressed: _remove,
                  style: button,
                  child: Text(l10n.lyricsRemoveImported),
                ),
            ],
          ),
        ],
      ),
    };
  }

  Widget _title(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
  );
}

class _SyncedLyrics extends StatefulWidget {
  const _SyncedLyrics({super.key, required this.lyrics, required this.services});

  final SyncedLyrics lyrics;
  final AppServices services;

  @override
  State<_SyncedLyrics> createState() => _SyncedLyricsState();
}

class _SyncedLyricsState extends State<_SyncedLyrics> {
  /// After the reader scrolls, the music is not followed for this long.
  static const _pause = Duration(seconds: 3);

  final _scroll = ScrollController();
  late List<GlobalKey> _keys = _newKeys();
  late int _current = _indexNow();
  Timer? _hold;

  List<GlobalKey> _newKeys() => List.generate(widget.lyrics.lines.length, (_) => GlobalKey());

  int _indexNow() => widget.lyrics.indexAt(widget.services.player.position.value.inMilliseconds);

  @override
  void initState() {
    super.initState();
    widget.services.player.position.addListener(_moved);
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow(animate: false));
  }

  @override
  void didUpdateWidget(_SyncedLyrics old) {
    super.didUpdateWidget(old);
    if (old.lyrics == widget.lyrics) return;
    _keys = _newKeys();
    _current = _indexNow();
  }

  @override
  void dispose() {
    widget.services.player.position.removeListener(_moved);
    _hold?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _moved() {
    final index = _indexNow();
    if (index == _current) return;
    setState(() => _current = index);
    if (_hold == null) WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  /// Brings the line being sung to a third of the way down.
  void _follow({bool animate = true}) {
    if (!mounted || !_scroll.hasClients || _current < 0) return;
    final line = _keys[_current].currentContext?.findRenderObject();
    if (line == null) return;
    final target = RenderAbstractViewport.of(line)
        .getOffsetToReveal(line, 0.33)
        .offset
        .clamp(_scroll.position.minScrollExtent, _scroll.position.maxScrollExtent);
    if (animate) {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _scroll.jumpTo(target);
    }
  }

  bool _scrolledByHand(ScrollNotification notification) {
    final byHand =
        notification is UserScrollNotification && notification.direction != ScrollDirection.idle;
    if (byHand) {
      _hold?.cancel();
      _hold = Timer(_pause, () {
        _hold = null;
        _follow();
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => NotificationListener<ScrollNotification>(
      onNotification: _scrolledByHand,
      // All lines are laid out at once, so any of them can be scrolled to exactly.
      child: SingleChildScrollView(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(16, constraints.maxHeight / 3, 16, constraints.maxHeight / 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, line) in widget.lyrics.lines.indexed)
              InkWell(
                key: _keys[i],
                borderRadius: BorderRadius.circular(12),
                onTap: () => widget.services.player.seek(Duration(milliseconds: line.timeMs)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                      color: Colors.white.withValues(
                        alpha: i == _current ? 1 : (i < _current ? 0.45 : 0.6),
                      ),
                      fontSize: i == _current ? 24 : 20,
                      height: 1.3,
                      fontWeight: i == _current ? FontWeight.bold : FontWeight.w500,
                    ),
                    child: Text(line.text.isEmpty ? '♪' : line.text),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
