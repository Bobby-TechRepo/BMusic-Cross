import 'dart:io';
import 'dart:typed_data';

import 'package:bmusic/app_info.dart';
import 'package:bmusic/data/app_settings.dart';
import 'package:bmusic/data/json_store.dart';
import 'package:bmusic/data/library/folder_library_source.dart';
import 'package:bmusic/data/library/folder_scanner.dart';
import 'package:bmusic/data/models/folders.dart';
import 'package:bmusic/data/models/library_search.dart';
import 'package:bmusic/data/models/song_sort.dart';
import 'package:bmusic/utils/panes.dart';
import 'package:bmusic/utils/shortcuts.dart';
import 'package:bmusic/utils/text.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'helpers.dart';

/// A silent WAV file of [seconds], small enough to make many.
void writeWav(String path, {int seconds = 2}) {
  const rate = 800;
  final length = rate * seconds;
  final data = BytesBuilder()
    ..add('RIFF'.codeUnits)
    ..add(_u32(36 + length))
    ..add('WAVEfmt '.codeUnits)
    ..add(_u32(16))
    ..add([1, 0, 1, 0])
    ..add(_u32(rate))
    ..add(_u32(rate))
    ..add([1, 0, 8, 0])
    ..add('data'.codeUnits)
    ..add(_u32(length))
    ..add(List.filled(length, 128));
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data.takeBytes());
}

List<int> _u32(int value) => [for (var i = 0; i < 4; i++) (value >> (8 * i)) & 255];

void main() {
  test('the version in Settings matches pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.split(':').last.trim().split('+').first, appVersion);
  });

  group('folder scanning', () {
    late Directory temp;
    late String index, music, extra;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('bmusic_scan');
      index = p.join(temp.path, 'index.json');
      music = p.join(temp.path, 'Music');
      extra = p.join(temp.path, 'Extra');
      writeWav(p.join(music, 'One.wav'));
      writeWav(p.join(music, 'Sub', 'Deep', 'Déjà vu #2.wav'));
      writeWav(p.join(extra, 'Three.wav'));
      File(p.join(music, 'notes.txt')).writeAsStringSync('no music');
      File(p.join(music, 'broken.mp3')).writeAsStringSync('not really an mp3');
    });
    tearDown(() => temp.deleteSync(recursive: true));

    Future<Set<String>> scan(List<String> roots) async => {
      for (final s in await FolderScanner.scan(index, roots)) s.displayName,
    };

    test('finds music in every folder, and in folders inside them', () async {
      final found = await FolderScanner.scan(index, [music, extra]);
      expect(
        found.map((s) => s.displayName),
        containsAll(['One.wav', 'Déjà vu #2.wav', 'Three.wav']),
      );
      expect(found.map((s) => s.displayName), isNot(contains('notes.txt')));
      final one = found.firstWhere((s) => s.displayName == 'One.wav');
      expect(one.title, 'One');
      expect(one.durationMs, 2000);
      expect(one.id, greaterThan(0));
    });

    test('a folder chosen twice or inside another is not counted twice', () async {
      final found = await FolderScanner.scan(index, [music, p.join(music, 'Sub'), music]);
      expect(found.where((s) => s.displayName == 'Déjà vu #2.wav'), hasLength(1));
    });

    test('a missing folder is skipped', () async {
      expect(await scan([p.join(temp.path, 'Nowhere'), extra]), {'Three.wav'});
    });

    test('notices added and deleted files, and keeps song IDs', () async {
      int idOf(List<dynamic> songs) => songs.firstWhere((s) => s.displayName == 'One.wav').id;
      final before = await FolderScanner.scan(index, [music]);
      File(p.join(music, 'Sub', 'Deep', 'Déjà vu #2.wav')).deleteSync();
      writeWav(p.join(music, 'New.wav'));
      final after = await FolderScanner.scan(index, [music]);
      expect(after.map((s) => s.displayName), contains('New.wav'));
      expect(after.map((s) => s.displayName), isNot(contains('Déjà vu #2.wav')));
      expect(idOf(after), idOf(before));
      final cached = await FolderScanner.readIndex(index, [music]);
      expect(cached!.map((s) => s.id).toSet(), after.map((s) => s.id).toSet());
    });

    test('adding a folder in Settings triggers a reload that includes it', () async {
      final settings = AppSettings(JsonStore(File(p.join(temp.path, 'settings.json'))));
      final source = FolderLibrarySource(settings, index, systemFolder: music);
      final names = (await source.load()).map((s) => s.displayName);
      expect(names, contains('One.wav'));
      expect(names, isNot(contains('Three.wav')));
      final changed = source.changes.first;
      await source.addFolder(extra);
      await changed.timeout(const Duration(seconds: 10));
      expect((await source.load()).map((s) => s.displayName), contains('Three.wav'));
      source.dispose();
      await pumpEventQueue();
    });
  });

  group('folder tree', () {
    test('Windows paths under two chosen folders', () {
      final root = FolderTree.build(
        [
          song(1, path: r'C:\Users\me\Music\A\one.mp3'),
          song(2, path: r'C:\Users\me\Music\two.mp3'),
          song(3, path: r'D:\Tunes\three.mp3'),
        ],
        roots: [r'C:\Users\me\Music', r'D:\Tunes\'],
      );
      expect(root.folders.map((f) => f.name), ['Music', 'Tunes']);
      expect(root.songCount, 3);
      expect(root.folders.first.folders.single.name, 'A');
      expect(root.trail('C:/Users/me/Music/A').map((f) => f.name), ['', 'Music', 'A']);
      expect(root.nearestTrail('C:/Users/me/Music/Gone').last.name, 'Music');
    });

    test('Android storage and SD card', () {
      final root = FolderTree.build([
        song(1, path: '/storage/1234-ABCD/b.mp3'),
        song(2, path: '/storage/emulated/0/Music/a.mp3'),
      ]);
      expect(root.folders.map((f) => f.volume), [VolumeKind.internal, VolumeKind.external]);
      expect(root.allSongs().map((s) => s.id), [2, 1]);
    });

    test('a single volume is opened directly', () {
      final root = FolderTree.build([song(1, path: '/storage/emulated/0/Music/a.mp3')]);
      expect(root.folders.single.name, 'Music');
    });
  });

  test('sorting ignores case and accents', () {
    final list = [
      song(1, title: 'beta', ms: 1, added: 3),
      song(2, title: 'Éclair', ms: 3, added: 1),
      song(3, title: 'Alpha', ms: 2, added: 2),
      song(4, title: 'zebra', ms: 4, added: 4),
    ];
    List<int> ids(SongSort sort) => [for (final s in sortedForDisplay(list, sort)) s.id];
    expect(ids(SongSort.title), [3, 1, 2, 4]);
    expect(ids(SongSort.dateAdded), [4, 1, 3, 2]);
    expect(ids(SongSort.duration), [4, 2, 3, 1]);
    expect(SongSort.fromName('nonsense'), SongSort.title);
  });

  test('search ignores accents, needs every word, and ranks prefixes first', () {
    final list = [
      song(1, title: 'My Halo', artist: 'Beyoncé'),
      song(2, title: 'Halo', artist: 'Beyoncé'),
      song(3, title: 'Other', artist: 'Someone'),
    ];
    List<int> find(String query) => [
      for (final s in LibrarySearch.search(
        query,
        songs: list,
        albums: const [],
        artists: const [],
        playlists: const [],
      ).songs)
        s.id,
    ];
    expect(find('halo'), [2, 1]);
    expect(find('beyonce my'), [1]);
    expect(find('  '), isEmpty);
  });

  test('text helpers', () {
    expect(sectionLetter('Élan'), 'E');
    expect(sectionLetter('9 lives'), '#');
    expect(sectionLetter(null), '#');
    expect(formatTime(187000), '03:07');
    expect(speedLabel(1), '1×');
    expect(speedLabel(1.25), '1.25×');
  });

  test('screens move between the phone and wide layouts', () {
    bool isRight(String s) => s == 'player' || s == 'settings';
    final wide = splitForWide(
      ['home', 'album', 'player', 'settings'],
      home: 'home',
      player: 'player',
      isRight: isRight,
    );
    expect(wide.left, ['home', 'album']);
    expect(wide.right, ['player', 'settings']);
    expect(mergeForPhone(wide.left, wide.right, player: 'player'), ['home', 'album', 'settings']);
  });

  test('keyboard shortcuts', () {
    expect(shortcutFor(LogicalKeyboardKey.space), ShortcutAction.playPause);
    expect(shortcutFor(LogicalKeyboardKey.arrowRight), null);
    expect(shortcutFor(LogicalKeyboardKey.arrowRight, command: true), ShortcutAction.next);
    expect(shortcutFor(LogicalKeyboardKey.keyN, shift: true), ShortcutAction.next);
    expect(shortcutFor(LogicalKeyboardKey.keyF, command: true), ShortcutAction.search);
    expect(shortcutFor(LogicalKeyboardKey.mediaTrackNext), ShortcutAction.next);
    expect(shortcutFor(LogicalKeyboardKey.space, alt: true), null);
  });
}
