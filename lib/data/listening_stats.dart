/// The time windows of the statistics screen.
enum StatsPeriod {
  week(7),
  month(30),
  all(null);

  const StatsPeriod(this.days);

  final int? days;

  DateTime since(DateTime now) =>
      days == null ? DateTime.fromMillisecondsSinceEpoch(0) : now.subtract(Duration(days: days!));
}

/// One bar of the activity chart: a day, or a month for "all time".
class ActivityBucket {
  const ActivityBucket(this.start, this.plays);

  final DateTime start;
  final int plays;
}

class SongPlays {
  const SongPlays({
    required this.song,
    required this.title,
    required this.artist,
    required this.plays,
  });

  final int song;
  final String title;
  final String artist;
  final int plays;
}

class ArtistPlays {
  const ArtistPlays(this.artist, this.plays);

  final String artist;
  final int plays;
}

class ListeningStats {
  const ListeningStats({
    this.plays = 0,
    this.distinctSongs = 0,
    this.listenedMs = 0,
    this.days = 0,
    this.topSongs = const [],
    this.topArtists = const [],
    this.activity = const [],
  });

  static const chartMonths = 12;

  final int plays;
  final int distinctSongs;

  /// Estimated from the songs' lengths.
  final int listenedMs;

  /// Days the period covers; for "all time", since the first song played.
  final int days;
  final List<SongPlays> topSongs;
  final List<ArtistPlays> topArtists;
  final List<ActivityBucket> activity;

  int get dailyAverageMs => days > 0 ? listenedMs ~/ days : 0;
}

/// Groups listening times into bars: one per day for [StatsPeriod.week] and
/// [StatsPeriod.month], ending today, else one per month for the last year.
List<ActivityBucket> activityBuckets(StatsPeriod period, List<DateTime> listens, DateTime now) {
  final days = period.days;
  // Through the calendar, not by adding 24 hours: some days are longer or shorter.
  final starts = [
    if (days != null)
      for (var back = days - 1; back >= 0; back--) DateTime(now.year, now.month, now.day - back)
    else
      for (var back = ListeningStats.chartMonths - 1; back >= 0; back--)
        DateTime(now.year, now.month - back),
  ];
  final plays = <DateTime, int>{for (final start in starts) start: 0};
  for (final time in listens) {
    final bucket = DateTime(time.year, time.month, days == null ? 1 : time.day);
    if (plays[bucket] case final count?) plays[bucket] = count + 1;
  }
  return [for (final start in starts) ActivityBucket(start, plays[start]!)];
}
