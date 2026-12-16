import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/listening_stats.dart';
import '../../data/models/song.dart';
import '../../l10n/l10n.dart';
import '../components/design_kit.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// How much was listened to in a period, when, and to what.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late final AppServices _services = AppScope.of(context);
  StatsPeriod _period = StatsPeriod.month;
  ListeningStats? _stats;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _services.userData.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _services.userData.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final period = _period;
    final stats = await _services.userData.stats(period);
    if (mounted && period == _period) setState(() => _stats = stats);
  }

  void _choose(StatsPeriod period) {
    setState(() {
      _period = period;
      _stats = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final c = context.colors;
    final stats = _stats;
    return Scaffold(
      backgroundColor: c.surfaceContainerLow,
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            backgroundColor: c.surfaceContainerLow,
            leading: AppIconButton(
              icon: AppIcons.materialSymbolsArrowBackIosNewRounded,
              label: l10n.back,
              onPressed: () => Navigator.maybePop(context),
            ),
            title: Text(l10n.statsTitle),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    32 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      SegmentedButton<StatsPeriod>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(value: StatsPeriod.week, label: Text(l10n.statsPeriodWeek)),
                          ButtonSegment(
                            value: StatsPeriod.month,
                            label: Text(l10n.statsPeriodMonth),
                          ),
                          ButtonSegment(value: StatsPeriod.all, label: Text(l10n.statsPeriodAll)),
                        ],
                        selected: {_period},
                        onSelectionChanged: (chosen) => _choose(chosen.single),
                      ),
                      if (stats == null)
                        const Padding(
                          padding: EdgeInsets.all(48),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (stats.plays == 0)
                        EmptyState(
                          icon: AppIcons.msBarChart,
                          title: l10n.statsEmptyTitle,
                          message: l10n.statsEmpty,
                        )
                      else ...[
                        _ListeningTime(stats),
                        Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: _Tile(AppIcons.msHeadphones, l10n.statsPlays, stats.plays),
                            ),
                            Expanded(
                              child: _Tile(
                                AppIcons.msMusicNote,
                                l10n.statsSongs,
                                stats.distinctSongs,
                              ),
                            ),
                          ],
                        ),
                        _Activity(stats.activity, period: _period),
                        _Card(
                          title: l10n.statsTopSongs,
                          child: Column(
                            children: [
                              for (final (i, entry) in stats.topSongs.indexed)
                                _Rank(
                                  rank: i + 1,
                                  title: entry.title,
                                  subtitle: displayArtist(l10n, entry.artist),
                                  plays: entry.plays,
                                  most: stats.topSongs.first.plays,
                                  leading: _SongCover(_services.library.songById(entry.song)),
                                ),
                            ],
                          ),
                        ),
                        _Card(
                          title: l10n.statsTopArtists,
                          child: Column(
                            children: [
                              for (final (i, entry) in stats.topArtists.indexed)
                                _Rank(
                                  rank: i + 1,
                                  title: displayArtist(l10n, entry.artist),
                                  plays: entry.plays,
                                  most: stats.topArtists.first.plays,
                                  leading: InitialAvatar(displayArtist(l10n, entry.artist)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "2h 05m", or "45 min" under an hour.
String _duration(L10n l10n, int ms) {
  final minutes = ms ~/ 60000;
  return minutes < 60
      ? l10n.statsMinutes(minutes)
      : l10n.statsHoursMinutes(minutes ~/ 60, (minutes % 60).toString().padLeft(2, '0'));
}

class _ListeningTime extends StatelessWidget {
  const _ListeningTime(this.stats);

  final ListeningStats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final c = context.colors;
    final quiet = c.onPrimaryContainer.withValues(alpha: 0.8);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.primaryContainer, c.tertiaryContainer],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(l10n.statsTime, style: context.text.labelLarge?.copyWith(color: quiet)),
            Text(
              _duration(l10n, stats.listenedMs),
              style: context.text.displaySmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: c.onPrimaryContainer,
              ),
            ),
            Text(
              l10n.statsHeroCaption(
                l10n.statsPlayCount(stats.plays),
                _duration(l10n, stats.dailyAverageMs),
              ),
              style: context.text.bodyMedium?.copyWith(color: quiet),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.label, this.value);

  final String icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => _Panel(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        spacing: 12,
        children: [
          IconTile(icon, size: 40, radius: 12, iconSize: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  maxLines: 1,
                  style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerHighest.withValues(alpha: 0.55),
    borderRadius: BorderRadius.circular(24),
    child: child,
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => _Panel(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(title, style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          child,
        ],
      ),
    ),
  );
}

/// Plays per day or month. Tap a bar to read it; otherwise the busiest one is named.
class _Activity extends StatefulWidget {
  const _Activity(this.buckets, {required this.period});

  final List<ActivityBucket> buckets;
  final StatsPeriod period;

  @override
  State<_Activity> createState() => _ActivityState();
}

class _ActivityState extends State<_Activity> {
  int? _selected;

  @override
  void didUpdateWidget(_Activity old) {
    super.didUpdateWidget(old);
    if (old.period != widget.period) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final dates = MaterialLocalizations.of(context);
    final buckets = widget.buckets;
    final monthly = widget.period == StatsPeriod.all;
    final most = buckets.map((bucket) => bucket.plays).fold(0, max);
    String dateOf(ActivityBucket bucket) =>
        monthly ? dates.formatMonthYear(bucket.start) : dates.formatMediumDate(bucket.start);

    final selected = _selected;
    final String subtitle;
    if (selected != null) {
      final bucket = buckets[selected];
      subtitle = l10n.statsActivitySelected(dateOf(bucket), l10n.statsPlayCount(bucket.plays));
    } else if (most == 0) {
      subtitle = l10n.statsActivityNone;
    } else {
      final peak = buckets.firstWhere((bucket) => bucket.plays == most);
      subtitle = l10n.statsActivityPeak(dateOf(peak), l10n.statsPlayCount(most));
    }

    String? labelOf(int index) {
      final start = buckets[index].start;
      return switch (widget.period) {
        StatsPeriod.week => dates.narrowWeekdays[start.weekday % 7],
        // Every seventh day back from today, so today has a label.
        StatsPeriod.month => (buckets.length - 1 - index) % 7 == 0 ? '${start.day}' : null,
        StatsPeriod.all => index.isOdd ? '${start.month}' : null,
      };
    }

    return _Card(
      title: l10n.statsActivity,
      subtitle: subtitle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: LayoutBuilder(
          builder: (context, constraints) => GestureDetector(
            onTapUp: (details) {
              final slot = constraints.maxWidth / buckets.length;
              final index = (details.localPosition.dx / slot).floor().clamp(0, buckets.length - 1);
              setState(() => _selected = index == _selected ? null : index);
            },
            child: TweenAnimationBuilder<double>(
              key: ValueKey(widget.period),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, growth, _) => CustomPaint(
                size: Size(constraints.maxWidth, 170),
                painter: _ChartPainter(
                  buckets: buckets,
                  most: max(most, 1),
                  growth: growth,
                  selected: selected,
                  labels: [for (var i = 0; i < buckets.length; i++) labelOf(i)],
                  colors: context.colors,
                  labelStyle: context.text.labelSmall!.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                  scaler: MediaQuery.textScalerOf(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.buckets,
    required this.most,
    required this.growth,
    required this.selected,
    required this.labels,
    required this.colors,
    required this.labelStyle,
    required this.scaler,
  });

  final List<ActivityBucket> buckets;
  final int most;
  final double growth;
  final int? selected;
  final List<String?> labels;
  final ColorScheme colors;
  final TextStyle labelStyle;
  final TextScaler scaler;

  TextPainter _text(String text) => TextPainter(
    text: TextSpan(text: text, style: labelStyle),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final base = size.height - 22;
    const top = 16.0;
    final guide = Paint()..color = colors.outlineVariant.withValues(alpha: 0.6);
    for (final share in [1.0, if (most > 1) 0.5]) {
      final y = base - (base - top) * share;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(min(x + 4, size.width), y), guide);
      }
      final value = most * share;
      if (value == value.roundToDouble()) {
        final text = _text('${value.round()}');
        text.paint(canvas, Offset(0, y - text.height - 1));
      }
    }
    canvas.drawLine(
      Offset(0, base),
      Offset(size.width, base),
      Paint()..color = colors.outlineVariant,
    );

    final slot = size.width / buckets.length;
    final width = min(slot - 2, 28.0);
    final radius = Radius.circular(min(4, width / 2));
    for (final (i, bucket) in buckets.indexed) {
      final left = slot * i + (slot - width) / 2;
      if (bucket.plays > 0) {
        final height = max((base - top) * bucket.plays / most * growth, radius.x * 2);
        final faded = selected != null && selected != i;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTRB(left, base - height, left + width, base),
            topLeft: radius,
            topRight: radius,
          ),
          Paint()..color = faded ? colors.primary.withValues(alpha: 0.45) : colors.primary,
        );
      }
      if (labels[i] case final label?) {
        final text = _text(label);
        final x = (left + width / 2 - text.width / 2).clamp(0.0, size.width - text.width);
        text.paint(canvas, Offset(x, base + 4));
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.buckets != buckets ||
      old.growth != growth ||
      old.selected != selected ||
      old.colors != colors;
}

class _SongCover extends StatelessWidget {
  const _SongCover(this.song);

  /// Null when the song is no longer in the library.
  final Song? song;

  @override
  Widget build(BuildContext context) => switch (song) {
    final song? => ArtworkThumb(song: song),
    null => const IconTile(AppIcons.msMusicNote, size: 48, radius: 10),
  };
}

/// One line of a ranking, with a bar comparing it with the first.
class _Rank extends StatelessWidget {
  const _Rank({
    required this.rank,
    required this.title,
    this.subtitle,
    required this.plays,
    required this.most,
    required this.leading,
  });

  final int rank;
  final String title;
  final String? subtitle;
  final int plays;
  final int most;
  final Widget leading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        spacing: 14,
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '$rank',
              style: context.text.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: rank <= 3 ? c.primary : c.onSurfaceVariant,
              ),
            ),
          ),
          leading,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ),
                    Text(
                      L10n.of(context).statsPlayCount(plays),
                      style: context.text.labelMedium?.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(color: c.onSurfaceVariant),
                  ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: ColoredBox(
                    color: c.surfaceContainerHighest,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: max(plays / most, 0.02),
                      child: Container(height: 4, color: c.primary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
