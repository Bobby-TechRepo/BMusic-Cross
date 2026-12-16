import 'dart:math';

import 'package:bmusic/data/models/media_source.dart';
import 'package:bmusic/playback/play_queue.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late PlayQueue queue;
  List<int> ids() => [for (final entry in queue.entries) entry.song.id];
  final five = [for (var i = 1; i <= 5; i++) song(i)];

  setUp(() => queue = PlayQueue(random: Random(7)));

  test('starts at the chosen song', () {
    queue.setSongs(five, 2, MediaSource.songs);
    expect(queue.current!.id, 3);
    expect(queue.currentEntry!.mediaId, 'songs#2|3');
  });

  test('shuffle keeps the current song and turning it off restores the order', () {
    queue.setSongs(five, 2, MediaSource.songs);
    queue.setShuffle(true);
    expect(queue.current!.id, 3);
    expect(queue.index, 0);
    expect(ids().toSet(), {1, 2, 3, 4, 5});
    queue.jumpTo(3);
    final playing = queue.current!.id;
    queue.setShuffle(false);
    expect(ids(), [1, 2, 3, 4, 5]);
    expect(queue.current!.id, playing);
  });

  test('next and previous follow the repeat mode', () {
    queue.setSongs(five, 4, MediaSource.songs);
    queue.repeatMode = RepeatMode.all;
    expect(queue.skipNextIndex, 0);
    queue.repeatMode = RepeatMode.off;
    expect(queue.skipNextIndex, null);
    expect(queue.autoNextIndex, null);
    queue.repeatMode = RepeatMode.one;
    expect(queue.autoNextIndex, 4);
    queue.jumpTo(1);
    expect(queue.autoNextIndex, 1);
    expect(queue.skipNextIndex, 2);
    expect(queue.skipPreviousIndex, 0);
  });

  test('play next goes after the current song, add to queue at the end', () {
    queue.setSongs(five, 1, MediaSource.songs);
    queue.insert([song(9)], next: true);
    queue.insert([song(8)], next: false);
    expect(ids(), [1, 2, 9, 3, 4, 5, 8]);
    expect(queue.current!.id, 2);
  });

  test('the same song can be queued twice and keeps separate entries', () {
    queue.insert([song(1), song(1)], next: false);
    expect(queue.entries.map((e) => e.mediaId).toSet(), hasLength(2));
  });

  test('songs queued while shuffled end up last when shuffle goes off', () {
    queue.shuffle = true;
    queue.setSongs(five, 0, MediaSource.songs);
    queue.insert([song(9)], next: true);
    expect(ids()[1], 9);
    queue.setShuffle(false);
    expect(ids(), [1, 2, 3, 4, 5, 9]);
  });

  test('removing entries keeps the current song in place', () {
    queue.setSongs(five, 2, MediaSource.songs);
    queue.removeAt(0);
    expect(queue.current!.id, 3);
    queue.removeAt(queue.index!);
    expect(queue.current!.id, 4);
    queue.removeAt(2);
    expect(queue.current!.id, 4);
    queue.removeAt(1);
    expect(queue.current!.id, 2);
    queue.removeAt(0);
    expect(queue.current, null);
    expect(queue.isEmpty, true);
  });

  test('moving entries around the current song', () {
    for (final (from, to, order) in [
      (0, 4, [2, 3, 4, 5, 1]),
      (4, 0, [5, 1, 2, 3, 4]),
      (2, 0, [3, 1, 2, 4, 5]),
    ]) {
      queue.setSongs(five, 2, MediaSource.songs);
      queue.move(from, to);
      expect(ids(), order);
      expect(queue.current!.id, 3);
    }
  });

  test('shuffled queue survives saving and restoring', () {
    queue.setSongs(five, 1, MediaSource.songs);
    queue.setShuffle(true);
    final restored = PlayQueue()
      ..restore(
        queue.entries,
        order: queue.sourceOrder,
        index: 3,
        shuffle: true,
        repeatMode: RepeatMode.off,
        context: 'album_4',
      );
    expect(restored.entries.map((e) => e.song.id), ids());
    restored.setShuffle(false);
    expect(restored.entries.map((e) => e.song.id), [1, 2, 3, 4, 5]);
  });

  test('restoring closes the gaps that deleted songs leave', () {
    final entries = [
      for (final id in [5, 1, 4]) QueueEntry('songs#0|$id', song(id)),
    ];
    queue
      ..restore(
        entries,
        order: [4, 0, 3],
        index: 0,
        shuffle: true,
        repeatMode: RepeatMode.all,
        context: MediaSource.songs,
      )
      ..setShuffle(false);
    expect(ids(), [1, 4, 5]);
    expect(queue.current!.id, 5);
  });

  test('media IDs', () {
    expect(MediaId.songId('album_3#2|77'), 77);
    expect(MediaId.songId('nonsense'), null);
    expect(MediaId.indexIn('album_3', 'album_3#2|77'), 2);
    expect(MediaId.indexIn('album_3', 'album_33#2|77'), null);
    expect(MediaId.indexIn('album_3', MediaId.queued(5, 77)), null);
  });
}
