import 'dart:math';

import '../data/models/media_source.dart';
import '../data/models/song.dart';

enum RepeatMode { off, one, all }

/// One entry of the queue. The same song can be queued twice; [mediaId] tells them apart.
class QueueEntry {
  const QueueEntry(this.mediaId, this.song);

  final String mediaId;
  final Song song;
}

/// The play queue: entries in play order, plus where each one was before shuffling, so
/// turning shuffle off puts the list back the way it was.
class PlayQueue {
  PlayQueue({Random? random}) : _random = random ?? Random();

  final Random _random;
  int _token = DateTime.now().microsecondsSinceEpoch;

  List<QueueEntry> _original = const [];
  List<int> _sourceOrder = const [];
  List<QueueEntry> _entries = const [];
  int? _index;

  String context = MediaSource.songs;
  bool shuffle = false;
  RepeatMode repeatMode = RepeatMode.all;

  /// Entries in play order.
  List<QueueEntry> get entries => _entries;
  int? get index => _index;

  /// For each entry in play order, its position before shuffling.
  List<int> get sourceOrder => _sourceOrder;

  QueueEntry? get currentEntry => _index == null ? null : _entries.elementAtOrNull(_index!);
  Song? get current => currentEntry?.song;
  bool get isEmpty => _entries.isEmpty;

  /// The entry that follows when the current song ends by itself.
  int? get autoNextIndex => repeatMode == RepeatMode.one ? _index : skipNextIndex;

  /// The entry the Next button goes to ("Repeat one" does not hold it back).
  int? get skipNextIndex {
    final index = _index;
    if (index == null) return null;
    if (index + 1 < _entries.length) return index + 1;
    return repeatMode == RepeatMode.all ? 0 : null;
  }

  int? get skipPreviousIndex {
    final index = _index;
    if (index == null) return null;
    if (index > 0) return index - 1;
    return repeatMode == RepeatMode.all ? _entries.length - 1 : null;
  }

  /// Replaces the queue with [songs] from [source], starting at [start].
  void setSongs(List<Song> songs, int start, String source) {
    context = source;
    _original = [
      for (final (i, song) in songs.indexed) QueueEntry(MediaId.entry(source, i, song.id), song),
    ];
    if (_original.isEmpty) return clear();
    final first = start.clamp(0, _original.length - 1);
    _order(shuffle ? _shuffledFrom(first) : _identity, shuffle ? 0 : first);
  }

  List<int> get _identity => List.generate(_original.length, (i) => i);

  /// All positions in random order, with [first] in front.
  List<int> _shuffledFrom(int first) => [
    first,
    ..._identity.where((i) => i != first).toList()..shuffle(_random),
  ];

  void _order(List<int> order, int index) {
    _sourceOrder = order;
    _entries = [for (final i in order) _original[i]];
    _index = index;
  }

  void clear() {
    _original = const [];
    _sourceOrder = const [];
    _entries = const [];
    _index = null;
  }

  void jumpTo(int index) {
    if (index >= 0 && index < _entries.length) _index = index;
  }

  /// Reorders the queue around the current song, which keeps playing.
  void setShuffle(bool enabled) {
    if (enabled == shuffle) return;
    shuffle = enabled;
    final index = _index;
    if (index == null) return;
    final source = _sourceOrder[index];
    enabled ? _order(_shuffledFrom(source), 0) : _order(_identity, source);
  }

  /// Adds songs after the current one, or at the end. Returns false if nothing was added.
  bool insert(List<Song> songs, {required bool next}) {
    if (songs.isEmpty) return false;
    final at = next && _index != null ? _index! + 1 : _entries.length;
    final added = [for (final song in songs) QueueEntry(MediaId.queued(_token++, song.id), song)];
    final firstSource = _original.length;
    _original = [..._original, ...added];
    _sourceOrder = [..._sourceOrder]
      ..insertAll(at, [for (var i = 0; i < added.length; i++) firstSource + i]);
    _entries = [..._entries]..insertAll(at, added);
    _index ??= 0;
    // Without shuffle the order on screen is the order to keep.
    if (!shuffle) _adoptPlayOrder();
    return true;
  }

  /// Removes an entry. When it was the current one, the entry after it becomes current.
  void removeAt(int index) {
    if (index < 0 || index >= _entries.length) return;
    final source = _sourceOrder[index];
    _original = [..._original]..removeAt(source);
    _sourceOrder = [
      for (final (i, position) in _sourceOrder.indexed)
        if (i != index) position > source ? position - 1 : position,
    ];
    _entries = [..._entries]..removeAt(index);
    final current = _index!;
    if (_entries.isEmpty) {
      _index = null;
    } else if (index < current) {
      _index = current - 1;
    } else if (index == current) {
      _index = min(index, _entries.length - 1);
    }
  }

  void move(int from, int to) {
    if (from == to || from < 0 || to < 0 || from >= _entries.length || to >= _entries.length) {
      return;
    }
    _entries = _moved(_entries, from, to);
    _sourceOrder = _moved(_sourceOrder, from, to);
    final current = _index!;
    if (current == from) {
      _index = to;
    } else if (from < current && to >= current) {
      _index = current - 1;
    } else if (from > current && to <= current) {
      _index = current + 1;
    }
    if (!shuffle) _adoptPlayOrder();
  }

  static List<T> _moved<T>(List<T> list, int from, int to) {
    final copy = [...list];
    copy.insert(to, copy.removeAt(from));
    return copy;
  }

  void _adoptPlayOrder() {
    _original = _entries;
    _sourceOrder = _identity;
  }

  /// Restores a saved queue exactly as it was. Gaps in [order], left by songs that are gone,
  /// are closed; an [order] of another length is ignored.
  void restore(
    List<QueueEntry> entries, {
    required List<int> order,
    required int index,
    required bool shuffle,
    required RepeatMode repeatMode,
    required String context,
  }) {
    this.context = context;
    this.shuffle = shuffle;
    this.repeatMode = repeatMode;
    if (entries.isEmpty) return clear();
    _entries = List.of(entries);
    _index = index.clamp(0, entries.length - 1);
    if (order.length != entries.length) return _adoptPlayOrder();
    final byRank = List.generate(entries.length, (i) => i)
      ..sort((a, b) => order[a].compareTo(order[b]));
    final positions = List.filled(entries.length, 0);
    for (final (rank, play) in byRank.indexed) {
      positions[play] = rank;
    }
    _sourceOrder = positions;
    _original = [for (final play in byRank) entries[play]];
  }

  /// Swaps in newer versions of the songs after the library was rescanned.
  void refreshSongs(Song? Function(int id) find) {
    QueueEntry fresh(QueueEntry entry) =>
        QueueEntry(entry.mediaId, find(entry.song.id) ?? entry.song);
    _entries = _entries.map(fresh).toList();
    _original = _original.map(fresh).toList();
  }
}
