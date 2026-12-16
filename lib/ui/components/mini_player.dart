import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';
import '../app_shell_controller.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'design_kit.dart';

/// The bar at the bottom of the phone layout; tapping it opens the player.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final player = AppScope.of(context).player;
    final c = context.colors;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final song = player.current;
        if (song == null) return const SizedBox.shrink();
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Material(
              color: c.surfaceContainerHigh,
              elevation: 6,
              borderRadius: BorderRadius.circular(22),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => AppShell.of(context).open(const PlayingRoute()),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                      child: Row(
                        children: [
                          ArtworkThumb(song: song, radius: 14),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  displayArtist(l10n, song.artist),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.bodySmall?.copyWith(
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton.filled(
                            onPressed: player.togglePlayPause,
                            tooltip: player.playing ? l10n.cdPause : l10n.cdPlay,
                            icon: AppIcon(
                              player.playing ? AppIcons.msPauseFill1 : AppIcons.msPlayArrowFill1,
                              color: c.onPrimary,
                            ),
                          ),
                          AppIconButton(
                            icon: AppIcons.msSkipNextFill1,
                            label: l10n.cdNext,
                            color: c.onSurface,
                            onPressed: player.next,
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
                      child: ValueListenableBuilder(
                        valueListenable: player.position,
                        builder: (_, position, _) {
                          final total = player.duration.inMilliseconds;
                          return ExcludeSemantics(
                            child: LinearProgressIndicator(
                              value: total == 0 ? 0 : (position.inMilliseconds / total).clamp(0, 1),
                              minHeight: 3,
                              color: c.primary,
                              backgroundColor: c.onSurface.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
