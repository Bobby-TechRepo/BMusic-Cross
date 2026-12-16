import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bmusic/data/lyrics/lyrics.dart';
import 'package:bmusic/data/lyrics/lyrics_repository.dart';
import 'package:bmusic/data/tags/audio_tags.dart';
import 'package:bmusic/data/tags/bytes.dart';
import 'package:bmusic/data/tags/id3.dart';
import 'package:bmusic/data/tags/ogg.dart';
import 'package:bmusic/data/tags/song_tags.dart';
import 'package:bmusic/data/tags/tag_file.dart';
import 'package:bmusic/data/tags/vorbis.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'helpers.dart';

/// Stands in for encoded sound; tag changes must never touch it.
final _audio = Uint8List.fromList(List.generate(70000, (i) => i * 7 % 251));
final _jpeg = TagPicture(
  Uint8List.fromList([0xFF, 0xD8, 0xFF, ...List.filled(90000, 5)]),
  'image/jpeg',
);

Uint8List _box(String type, List<int> content) =>
    joinBytes([be32(content.length + 8), latin1.encode(type), content]);

/// Small files with the structure of real ones, one per format.
Map<String, Uint8List> _samples() {
  final comments = VorbisComments('test', [
    ('TITLE', 'Old'),
    ('COMMENT', 'Keep me'),
    ('LYRICS', '[00:01.00]Hello'),
  ]).build();
  final frame = [0xFF, 0xFB, 0x90, 0x00, ...List.filled(413, 0)]; // 128 kbit/s, 44.1 kHz.

  const serial = 77;
  OggPage page(List<int> body, int flags, int position) {
    final page = OggPage.pack([Uint8List.fromList(body)], serial).single;
    page.header
      ..[5] = flags
      ..setAll(6, le32(position));
    return page;
  }

  final id = [...latin1.encode('OpusHead'), 1, 2, 0, 0, ...le32(48000), 0, 0, 0];
  final ogg = [
    page(id, 2, 0).numbered(0),
    for (final (i, page) in OggPage.pack([
      joinBytes([latin1.encode('OpusTags'), comments]),
    ], serial).indexed)
      page.numbered(i + 1),
    page(List.filled(5000, 9), 0, 48000).numbered(2),
    page(List.filled(5000, 8), 4, 96000).numbered(3),
  ];

  Uint8List movie(int audioAt) => _box('moov', [
    ..._box('mvhd', [...Uint8List(12), ...be32(1000), ...be32(5000), ...Uint8List(80)]),
    ..._box('trak', [
      ..._box(
        'mdia',
        _box('minf', _box('stbl', _box('stco', [0, 0, 0, 0, ...be32(1), ...be32(audioAt)]))),
      ),
      ..._box('udta', [1, 2, 3]), // Not boxes at all; some cameras do this.
    ]),
  ]);
  final brand = _box('ftyp', latin1.encode('M4A isom'));
  final audioAt = brand.length + movie(0).length + 8;

  List<int> chunk(String id, List<int> data) => [
    ...latin1.encode(id),
    ...le32(data.length),
    ...data,
  ];
  final wav = [
    ...latin1.encode('WAVE'),
    ...chunk('fmt ', [1, 0, 1, 0, ...le32(8000), ...le32(8000), 1, 0, 8, 0]),
    ...chunk('data', _audio),
    ...chunk('LIST', [...latin1.encode('INFO'), ...chunk('INAM', latin1.encode('Old\u0000'))]),
  ];
  return {
    'mp3': joinBytes([
      (Id3Tag.create()..apply(const TagEdit(text: {TagField.title: 'Old'}))).build(),
      for (var i = 0; i < 100; i++) frame,
    ]),
    'flac': joinBytes([
      latin1.encode('fLaC'),
      [0, 0, 0, 34],
      [...Uint8List(10), ...be24(44100 << 4), 0xF0, ...be32(441000), ...Uint8List(16)],
      [0x84, ...be24(comments.length)],
      comments,
      _audio,
    ]),
    'opus': joinBytes(ogg),
    'm4a': joinBytes([brand, movie(audioAt), _box('mdat', _audio)]),
    'wav': joinBytes([latin1.encode('RIFF'), le32(wav.length), wav]),
  };
}

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('bmusic_tags'));
  tearDown(() => temp.deleteSync(recursive: true));

  const edit = {
    TagField.title: 'Ünïcode 日本 🎵',
    TagField.artist: 'Beyoncé',
    TagField.album: 'Album',
    TagField.albumArtist: 'Various',
    TagField.genre: 'Afrobeats',
    TagField.year: '2021-05-14',
    TagField.track: '3/12',
    TagField.disc: '2',
    TagField.lyrics: 'One\nTwo',
  };

  for (final MapEntry(key: type, value: bytes) in _samples().entries) {
    test('$type: every tag can be written, read back and removed', () async {
      String file(String name) => p.join(temp.path, '$name.$type');
      File(file('0')).writeAsBytesSync(bytes);
      final length = readSongSync(file('0'))!.durationMs;
      expect(length, greaterThan(1000));

      await writeTags(
        file('0'),
        file('1'),
        TagEdit(text: edit, changePicture: true, picture: _jpeg),
      );
      final first = await readTags(file('1'));
      for (final MapEntry(key: field, :value) in edit.entries) {
        expect(first[field], value, reason: field.name);
      }
      expect(first.picture!.bytes, _jpeg.bytes);
      expect(readSongSync(file('1'))!.durationMs, length);

      // Only what was changed may change.
      await writeTags(file('1'), file('2'), const TagEdit(text: {TagField.title: 'Short'}));
      final second = await readTags(file('2'));
      expect(second[TagField.title], 'Short');
      expect(second[TagField.artist], 'Beyoncé');
      expect(second.picture!.bytes, _jpeg.bytes);

      await writeTags(
        file('2'),
        file('3'),
        TagEdit(
          text: {
            for (final field in TagField.values)
              if (field != TagField.title) field: '',
          },
          changePicture: true,
        ),
      );
      final third = await readTags(file('3'));
      expect(third.picture, null);
      expect(third[TagField.artist], '');
      expect(third[TagField.title], 'Short');
      expect(readSongSync(file('3'))!.durationMs, length);
    });
  }

  test('other comments are kept', () async {
    final path = p.join(temp.path, 'a.flac');
    File(path).writeAsBytesSync(_samples()['flac']!);
    await writeTags(path, '$path.new', const TagEdit(text: {TagField.title: 'New'}));
    final tags = await readTags('$path.new');
    expect(tags.text['COMMENT'], 'Keep me');
    expect(tags.lyrics, isA<SyncedLyrics>());
  });

  test('MP4: the index still points at the audio', () async {
    final path = p.join(temp.path, 'a.m4a');
    File(path).writeAsBytesSync(_samples()['m4a']!);
    await writeTags(path, '$path.new', TagEdit(text: edit, changePicture: true, picture: _jpeg));
    final bytes = File('$path.new').readAsBytesSync();
    final index = latin1.decode(bytes).indexOf('stco');
    final at = bytes.u32(index + 12);
    expect(bytes.sublist(at, at + _audio.length), _audio);
  });

  test('damaged files are refused, not written', () async {
    final path = p.join(temp.path, 'a.flac');
    File(path).writeAsBytesSync(_samples()['flac']!.sublist(0, 60));
    expect(
      writeTags(path, '$path.new', const TagEdit(text: {TagField.title: 'x'})),
      throwsA(isA<TagException>()),
    );
    final text = p.join(temp.path, 'b.mp3');
    File(text).writeAsStringSync('not music');
    expect((await readTags(text)).text, isEmpty);
  });

  test('ID3: old versions, numbered genres and synced lyrics', () {
    Uint8List tag(int version, List<int> frames) => joinBytes([
      latin1.encode('ID3'),
      [version, 0, 0],
      synchsafe(frames.length),
      frames,
    ]);
    List<int> frame(String id, List<int> data) => [
      ...latin1.encode(id),
      ...be32(data.length),
      0,
      0,
      ...data,
    ];
    final old = Id3Tag.parse(
      tag(2, [...latin1.encode('TT2'), ...be24(4), 0, ...latin1.encode('Hey')]),
    );
    expect(old.read()[TagField.title], 'Hey');
    final tags = Id3Tag.parse(
      tag(3, [
        ...frame('TCON', [0, ...latin1.encode('(17)')]),
        ...frame('SYLT', [
          0, ...latin1.encode('eng'), 2, 1, 0, //
          ...latin1.encode('Second'), 0, ...be32(2000),
          ...latin1.encode('First'), 0, ...be32(1000),
        ]),
      ]),
    ).read();
    expect(tags[TagField.genre], 'Rock');
    expect((tags.lyrics! as SyncedLyrics).lines.map((line) => line.text), ['First', 'Second']);
  });

  test('what may be typed into each field', () {
    expect(tagProblem(TagField.title, ' '), TagProblem.titleRequired);
    expect(tagProblem(TagField.year, '99'), TagProblem.notAYear);
    expect(tagProblem(TagField.year, '1999-12'), null);
    expect(tagProblem(TagField.track, '3/12'), null);
    expect(tagProblem(TagField.track, 'three'), TagProblem.notANumber);
    expect(tagProblem(TagField.artist, ''), null);
  });

  group('lyrics', () {
    test('LRC files', () {
      final lyrics =
          parseLyrics(
                '﻿[ar:Someone]\r\n[offset:+500]\r\n[00:10.5][00:20.50]Chorus\r\n'
                '[00:01:00]<00:01.00>First <00:01.50>words\r\n[00:30.00]\r\n',
              )!
              as SyncedLyrics;
      expect(lyrics.lines.map((line) => (line.timeMs, line.text)), [
        (500, 'First words'),
        (10000, 'Chorus'),
        (20000, 'Chorus'),
        (29500, ''),
      ]);
      expect([0, 500, 9999, 10000, 99999].map(lyrics.indexAt), [-1, 0, 0, 1, 3]);
      expect((parseLyrics('[Chorus]\nLa la\n')! as PlainLyrics).text, '[Chorus]\nLa la');
      expect(parseLyrics('[ti:Nothing]\n\n'), null);
    });

    test('imported lyrics win, then the file beside the song, then the tags', () async {
      final repository = LyricsRepository(
        p.join(temp.path, 'lyrics'),
        SongTagCache(read: (_) async => const AudioTags(text: {'LYRICS': 'From tags'})),
        readSidecars: true,
      );
      final track = song(5, path: p.join(temp.path, 'song.mp3'));
      Future<(String, bool)> load() async {
        final result = await repository.load(track);
        return ((result.lyrics! as PlainLyrics).text, result.imported);
      }

      expect(await load(), ('From tags', false));
      File(p.join(temp.path, 'song.lrc')).writeAsStringSync('Beside');
      expect(await load(), ('Beside', false));
      expect(await repository.import(track, '  '), false);
      expect(await repository.import(track, 'Imported'), true);
      expect(await load(), ('Imported', true));
      expect(await repository.allImported(), {5: 'Imported'});
      await repository.removeImported(track);
      expect(await load(), ('Beside', false));
    });
  });
}
