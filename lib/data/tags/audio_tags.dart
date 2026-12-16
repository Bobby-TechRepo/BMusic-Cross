import 'dart:typed_data';

import '../lyrics/lyrics.dart';
import 'replay_gain.dart';

/// The tags the editor can change, with the name each is kept under in [AudioTags.text].
enum TagField {
  title('TITLE'),
  artist('ARTIST'),
  album('ALBUM'),
  albumArtist('ALBUMARTIST'),
  genre('GENRE'),
  year('DATE'),
  track('TRACKNUMBER'),
  disc('DISCNUMBER'),
  lyrics('LYRICS');

  const TagField(this.key);

  final String key;
}

enum TagProblem { notAYear, notANumber, titleRequired }

final _year = RegExp(r'^\d{4}(-\d{2}(-\d{2})?)?$');
final _number = RegExp(r'^\d{1,4}(/\d{1,4})?$');

/// Why [value] cannot be saved in [field], or null when it can. Years may be full dates
/// (2021-05-14); track and disc may have a total ("3/12").
TagProblem? tagProblem(TagField field, String value) {
  final text = value.trim();
  return switch (field) {
    TagField.title => text.isEmpty ? TagProblem.titleRequired : null,
    TagField.year => text.isEmpty || _year.hasMatch(text) ? null : TagProblem.notAYear,
    TagField.track ||
    TagField.disc => text.isEmpty || _number.hasMatch(text) ? null : TagProblem.notANumber,
    _ => null,
  };
}

class TagPicture {
  const TagPicture(this.bytes, this.mimeType);

  /// For a picture the user picked; null when it is neither a JPEG nor a PNG.
  static TagPicture? detect(Uint8List bytes) {
    final mime = mimeOf(bytes);
    return mime == null ? null : TagPicture(bytes, mime);
  }

  static String? mimeOf(Uint8List bytes) {
    if (bytes.length > 3 && bytes[0] == 0xFF && bytes[1] == 0xD8) return 'image/jpeg';
    if (bytes.length > 8 && bytes[0] == 0x89 && bytes[1] == 0x50) return 'image/png';
    return null;
  }

  final Uint8List bytes;
  final String mimeType;
}

/// What a file's tags say, the same for every format.
class AudioTags {
  const AudioTags({this.text = const {}, this.syncedLyrics, this.picture});

  static const empty = AudioTags();

  /// Text tags by upper-case name, as in Vorbis comments. Only the first of several values.
  final Map<String, String> text;

  /// Lyrics stored with times in a format of their own (ID3 "SYLT").
  final SyncedLyrics? syncedLyrics;
  final TagPicture? picture;

  String operator [](TagField field) => field == TagField.lyrics
      ? text['LYRICS'] ?? text['UNSYNCEDLYRICS'] ?? text['SYNCEDLYRICS'] ?? ''
      : text[field.key] ?? '';

  ReplayGain get replayGain => ReplayGain.fromTags(text);

  /// Synced lyrics win over plain ones. Many taggers put timed LRC text in a plain field.
  Lyrics? get lyrics {
    if (syncedLyrics != null) return syncedLyrics;
    final found = [
      for (final key in const ['SYNCEDLYRICS', 'LYRICS', 'UNSYNCEDLYRICS'])
        if (text[key] case final value?) ?parseLyrics(value),
    ];
    return found.whereType<SyncedLyrics>().firstOrNull ?? found.firstOrNull;
  }

  AudioTags withoutPicture() => AudioTags(text: text, syncedLyrics: syncedLyrics);
}

/// Changes to write into a file. An empty text removes the tag.
class TagEdit {
  const TagEdit({this.text = const {}, this.changePicture = false, this.picture});

  final Map<TagField, String> text;
  final bool changePicture;

  /// The new cover, or null to remove it; only used with [changePicture].
  final TagPicture? picture;

  bool get isEmpty => text.isEmpty && !changePicture;
}

/// The file is damaged, or uses a layout that cannot be changed safely.
class TagException implements Exception {
  const TagException(this.message);

  final String message;

  @override
  String toString() => message;
}
