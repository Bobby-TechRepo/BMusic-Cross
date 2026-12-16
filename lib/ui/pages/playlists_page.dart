import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';
import '../app_shell_controller.dart';
import '../components/design_kit.dart';
import '../components/library_tiles.dart';
import '../playlist_actions.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'library_pages.dart';
import 'playlist_option.dart';

/// The Playlists tab: the built-in playlists, then the user's own.
class PlaylistsPage extends StatelessWidget {
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    final shell = AppShell.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([services.library, services.userData]),
      builder: (context, _) {
        final playlists = services.userData.playlists;
        final counts = {
          PlaylistOption.favourites: services.userData.favourites.length,
          PlaylistOption.recentlyAdded: services.library.recentlyAdded.length,
        };
        return LayoutBuilder(
          builder: (context, constraints) => CustomScrollView(
            key: const PageStorageKey('playlists'),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: constraints.maxWidth < compactWidth
                        ? 2
                        : max(3, constraints.maxWidth ~/ 220),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: max(132, MediaQuery.textScalerOf(context).scale(132)),
                  ),
                  itemCount: PlaylistOption.values.length,
                  itemBuilder: (_, index) {
                    final option = PlaylistOption.values[index];
                    return _BuiltInTile(
                      option: option,
                      count: counts[option],
                      onTap: () => shell.open(PlaylistRoute.builtIn(option)),
                    );
                  },
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.customPlaylists, style: context.text.titleMedium),
                            if (playlists.isNotEmpty)
                              Text(
                                l10n.playlistCount(playlists.length),
                                style: context.text.bodySmall?.copyWith(
                                  color: context.colors.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      TonalIconButton(
                        icon: AppIcons.msFileOpen,
                        label: l10n.importM3u,
                        onPressed: () => importPlaylist(context),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                // Room for the "+" button below the last row.
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                sliver: playlists.isEmpty
                    ? SliverToBoxAdapter(child: _noPlaylists(context, l10n))
                    : SliverList.builder(
                        itemCount: playlists.length,
                        itemBuilder: (context, index) => PlaylistRow(
                          playlist: playlists[index],
                          onTap: () => shell.open(PlaylistRoute.custom(playlists[index].id)),
                          onMenu: () => openPlaylistMenu(context, playlists[index], fromList: true),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _noPlaylists(BuildContext context, L10n l10n) {
    final muted = context.colors.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        spacing: 14,
        children: [
          AppIcon(AppIcons.msQueueMusic, color: muted),
          Expanded(
            child: Text(
              l10n.noCustomPlaylists,
              style: context.text.bodyMedium?.copyWith(color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _BuiltInTile extends StatelessWidget {
  const _BuiltInTile({required this.option, required this.onTap, this.count});

  final PlaylistOption option;
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Material(
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Ink.image(
        image: ResizeImage(AssetImage(option.image), width: 640),
        fit: BoxFit.cover,
        child: InkWell(
          onTap: onTap,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x26000000), Color(0xB8000000)],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(
                    option.icon,
                    size: 36,
                    radius: 18,
                    iconSize: 20,
                    background: Colors.white.withValues(alpha: 0.20),
                    foreground: Colors.white,
                  ),
                  const Spacer(),
                  Text(
                    option.title(l10n),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (count != null)
                    Text(
                      l10n.searchSongsCount(count!),
                      style: context.text.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
