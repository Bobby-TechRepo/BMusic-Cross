import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'design_kit.dart';
import 'song_row.dart';

/// The play queue, to reorder, trim, save as a playlist or clear.
class QueueView extends StatelessWidget {
  const QueueView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    final player = services.player;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final queue = player.queue;
        final index = player.queueIndex ?? -1;
        final upcoming = queue.skip(index + 1).map((entry) => entry.song).toList();
        final accent = onDarkAccent(context);
        return Column(
          children: [
            if (player.current case final song?)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  spacing: 14,
                  children: [
                    ArtworkThumb(
                      song: song,
                      size: 56,
                      radius: 12,
                      background: Colors.white.withValues(alpha: 0.10),
                      foreground: Colors.white.withValues(alpha: 0.7),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            l10n.nowPlaying.toUpperCase(),
                            style: context.text.labelSmall?.copyWith(color: accent),
                          ),
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleMedium?.copyWith(color: Colors.white),
                          ),
                          Text(
                            displayArtist(l10n, song.artist),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.68),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: PlayingBars(color: accent, animate: player.playing),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.queueUpNext,
                          style: context.text.titleMedium?.copyWith(color: Colors.white),
                        ),
                        Text(
                          queue.isEmpty
                              ? l10n.queueCount(0)
                              : l10n.songRowSubtitle(
                                  l10n.searchSongsCount(upcoming.length),
                                  totalDurationText(l10n, totalDurationMs(upcoming)),
                                ),
                          style: context.text.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.62),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _action(
                    AppIcons.msPlaylistAdd,
                    l10n.saveAsPlaylist,
                    queue.isEmpty ? null : () => _save(context),
                  ),
                  _action(
                    AppIcons.msDelete,
                    l10n.clearQueue,
                    queue.isEmpty ? null : () => _clear(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                buildDefaultDragHandles: false,
                padding: const EdgeInsets.only(bottom: 16),
                itemExtent: SongRow.height(context),
                itemCount: queue.length,
                onReorderItem: player.moveInQueue,
                proxyDecorator: (child, _, _) => Material(
                  color: const Color(0xFF2A2C33),
                  elevation: 12,
                  borderRadius: BorderRadius.circular(16),
                  child: child,
                ),
                itemBuilder: (context, i) => SongRow(
                  key: ValueKey(queue[i].mediaId),
                  song: queue[i].song,
                  colors: SongRowColors.onDark(context),
                  current: i == index,
                  playing: player.playing,
                  dimmed: i < index,
                  dragIndex: i,
                  onRemove: () => player.removeFromQueue(i),
                  onTap: () => player.playQueueIndex(i),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _action(String icon, String label, VoidCallback? onPressed) => IconButton(
    onPressed: onPressed,
    tooltip: label,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: 0.12),
      disabledBackgroundColor: Colors.white.withValues(alpha: 0.05),
    ),
    icon: AppIcon(icon, color: Colors.white.withValues(alpha: onPressed == null ? 0.38 : 1)),
  );

  Future<void> _save(BuildContext context) async {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    final shell = AppShell.of(context);
    final songs = [for (final entry in services.player.queue) entry.song];
    final name = await askPlaylistName(context, title: l10n.saveAsPlaylist, confirm: l10n.save);
    if (name == null) return;
    await services.userData.createPlaylist(name, songs);
    shell.showMessage(l10n.savedAsPlaylist(name));
  }

  Future<void> _clear(BuildContext context) async {
    final l10n = L10n.of(context);
    final player = AppScope.of(context).player;
    final confirmed = await confirmAction(
      context,
      title: l10n.clearQueue,
      message: l10n.clearQueueMessage,
      confirm: l10n.clearQueue,
    );
    if (confirmed) player.clearQueue();
  }
}
