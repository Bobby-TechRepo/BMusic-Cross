import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/models/song.dart';
import '../../data/tags/tag_editor.dart';
import '../../data/user_data.dart';
import '../../l10n/l10n.dart';
import '../../platform/android_bridge.dart';
import '../../platform/desktop.dart';
import '../../playback/sleep_timer.dart';
import '../../utils/text.dart';
import '../app_shell.dart';
import '../app_shell_controller.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'design_kit.dart';

/// Opens a bottom sheet over the whole window, whichever side asked for it.
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 12),
      child: SafeArea(top: false, child: builder(context)),
    ),
  ),
);

class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.leading, required this.title, this.subtitle});

  final Widget leading;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
        child: Row(
          spacing: 16,
          children: [
            leading,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SheetDivider(),
    ],
  );
}

class SheetDivider extends StatelessWidget {
  const SheetDivider({super.key});

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    indent: 24,
    endIndent: 24,
    color: context.colors.outlineVariant.withValues(alpha: 0.6),
  );
}

class SheetIconTile extends StatelessWidget {
  const SheetIconTile(this.icon, {super.key, this.size = 56});

  final String icon;
  final double size;

  @override
  Widget build(BuildContext context) => IconTile(
    icon,
    size: size,
    radius: 16,
    iconSize: size / 2,
    background: context.colors.primaryContainer,
    foreground: context.colors.onPrimaryContainer,
  );
}

/// A row of large buttons for what people do most.
class SheetQuickActions extends StatelessWidget {
  const SheetQuickActions(this.actions, {super.key});

  final List<SheetQuickAction> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [for (final action in actions) Expanded(child: action)],
      ),
    ),
  );
}

class SheetQuickAction extends StatelessWidget {
  const SheetQuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.description,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  /// A fuller label for screen readers.
  final String? description;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: description,
      child: Material(
        color: active ? c.primaryContainer : c.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                AppIcon(icon, color: active ? c.primary : c.onSurface),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium?.copyWith(
                    color: active ? c.onPrimaryContainer : c.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SheetAction extends StatelessWidget {
  const SheetAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
    this.highlighted = false,
    this.chevron = false,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;
  final bool highlighted;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = destructive
        ? c.error
        : highlighted
        ? c.primary
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            spacing: 18,
            children: [
              AppIcon(icon, color: accent ?? c.onSurfaceVariant),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyLarge?.copyWith(color: accent ?? c.onSurface),
                ),
              ),
              if (chevron) AppIcon(AppIcons.msChevronRight, color: c.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// The actions for one song, the same in every list. [onRemove] adds "Remove from playlist".
Future<void> showSongMenu(BuildContext context, Song song, {VoidCallback? onRemove}) {
  final shell = AppShell.of(context);
  return showAppSheet(context, (_) => _SongMenu(song: song, shell: shell, onRemove: onRemove));
}

class _SongMenu extends StatefulWidget {
  const _SongMenu({required this.song, required this.shell, this.onRemove});

  final Song song;
  final AppShellController shell;
  final VoidCallback? onRemove;

  @override
  State<_SongMenu> createState() => _SongMenuState();
}

class _SongMenuState extends State<_SongMenu> {
  bool _choosingPlaylist = false;
  bool _canEditTags = isDesktop;

  @override
  void initState() {
    super.initState();
    if (_canEditTags) return;
    TagEditor.isSupported().then((supported) {
      if (mounted && supported) setState(() => _canEditTags = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    // Rows saved in a playlist lack some details that the live library has.
    final song = services.library.songById(widget.song.id) ?? widget.song;
    return Column(
      children: [
        SheetHeader(
          leading: ArtworkThumb(song: song, size: 56, radius: 14),
          title: song.title,
          subtitle: l10n.songRowSubtitle(displayArtist(l10n, song.artist), song.album),
        ),
        ..._choosingPlaylist && !song.isExternal
            ? _playlists(context, l10n, services, song)
            : _actions(context, l10n, services, song),
      ],
    );
  }

  void _close() => Navigator.pop(context);

  List<Widget> _actions(BuildContext context, L10n l10n, AppServices services, Song song) {
    final favourite = services.userData.isFavourite(song.id);
    final shell = widget.shell;
    return [
      SheetQuickActions([
        SheetQuickAction(
          icon: AppIcons.msQueuePlayNext,
          label: l10n.playNext,
          onTap: () {
            services.player.playNext(song);
            shell.showMessage(l10n.playingNext(song.title));
            _close();
          },
        ),
        SheetQuickAction(
          icon: AppIcons.msPlaylistPlay,
          label: l10n.addToQueue,
          onTap: () {
            services.player.addToQueue([song]);
            shell.showMessage(l10n.addedToQueue(song.title));
            _close();
          },
        ),
        if (!song.isExternal)
          SheetQuickAction(
            icon: favourite ? AppIcons.msFavoriteFill1 : AppIcons.msFavorite,
            label: l10n.favourite,
            description: favourite ? l10n.removeFromFavourites : l10n.addToFavourites,
            active: favourite,
            onTap: () {
              services.userData.toggleFavourite(song);
              _close();
            },
          ),
      ]),
      if (song.isExternal) ...[
        const SizedBox(height: 8),
      ] else
        SheetAction(
          icon: AppIcons.msPlaylistAdd,
          label: l10n.addToPlaylist,
          chevron: true,
          onTap: () => setState(() => _choosingPlaylist = true),
        ),
      if (services.library.albumById(song.albumId) != null)
        SheetAction(
          icon: AppIcons.msAlbum,
          label: l10n.goToAlbum,
          onTap: () {
            _close();
            shell.open(AlbumRoute(song.albumId));
          },
        ),
      if (services.library.artistById(song.artistId) != null)
        SheetAction(
          icon: AppIcons.msPerson,
          label: l10n.goToArtist,
          onTap: () {
            _close();
            shell.open(ArtistRoute(song.artistId));
          },
        ),
      if (_canEditTags && TagEditor.canEdit(song))
        SheetAction(
          icon: AppIcons.msEditNote,
          label: l10n.editTags,
          onTap: () {
            _close();
            shell.open(TagEditorRoute(song.id));
          },
        ),
      if (!isDesktop && !song.isExternal)
        SheetAction(
          icon: AppIcons.msShare,
          label: l10n.share,
          onTap: () {
            _close();
            AndroidBridge.shareSong(song);
          },
        )
      else if (song.path.isNotEmpty)
        SheetAction(
          icon: AppIcons.msFolder,
          label: l10n.showInFolder,
          onTap: () {
            _close();
            showInFileManager(song.path);
          },
        ),
      if (widget.onRemove != null)
        SheetAction(
          icon: AppIcons.msRemoveCircle,
          label: l10n.removeFromPlaylist,
          destructive: true,
          onTap: () {
            widget.onRemove!();
            _close();
          },
        ),
    ];
  }

  List<Widget> _playlists(BuildContext context, L10n l10n, AppServices services, Song song) => [
    const SizedBox(height: 8),
    SheetAction(
      icon: AppIcons.msArrowBack,
      label: l10n.addToPlaylist,
      highlighted: true,
      onTap: () => setState(() => _choosingPlaylist = false),
    ),
    SheetAction(
      icon: AppIcons.msAdd,
      label: l10n.newPlaylist,
      onTap: () async {
        final name = await askPlaylistName(
          context,
          title: l10n.newPlaylist,
          confirm: l10n.btnCreate,
        );
        if (name == null) return;
        await services.userData.createPlaylist(name, [song]);
        widget.shell.showMessage(l10n.addedToPlaylist(name));
        if (mounted) _close();
      },
    ),
    for (final playlist in services.userData.playlists)
      SheetAction(
        icon: AppIcons.msQueueMusic,
        label: playlist.name,
        onTap: () {
          services.userData.addToPlaylist(playlist.id, [song]);
          widget.shell.showMessage(l10n.addedToPlaylist(playlist.name));
          _close();
        },
      ),
  ];
}

enum PlaylistMenuAction { play, shuffle, addSongs, open, rename, edit, export, delete }

/// The actions for one of the user's playlists. Returns the chosen one.
Future<PlaylistMenuAction?> showPlaylistMenu(
  BuildContext context,
  Playlist playlist, {
  required bool fromList,
}) => showAppSheet<PlaylistMenuAction>(context, (context) {
  final l10n = L10n.of(context);
  void Function() pick(PlaylistMenuAction action) =>
      () => Navigator.pop(context, action);
  return Column(
    children: [
      SheetHeader(
        leading: const SheetIconTile(AppIcons.msQueueMusic),
        title: playlist.name,
        subtitle: l10n.searchSongsCount(playlist.count),
      ),
      SheetQuickActions([
        SheetQuickAction(
          icon: AppIcons.msPlayArrowFill1,
          label: l10n.play,
          onTap: pick(PlaylistMenuAction.play),
        ),
        SheetQuickAction(
          icon: AppIcons.msShuffle,
          label: l10n.shuffle,
          onTap: pick(PlaylistMenuAction.shuffle),
        ),
        SheetQuickAction(
          icon: AppIcons.msPlaylistAdd,
          label: l10n.addSongs,
          onTap: pick(PlaylistMenuAction.addSongs),
        ),
      ]),
      if (fromList)
        SheetAction(
          icon: AppIcons.msOpenInNew,
          label: l10n.open,
          onTap: pick(PlaylistMenuAction.open),
        ),
      SheetAction(
        icon: AppIcons.msDriveFileRenameOutline,
        label: l10n.rename,
        onTap: pick(PlaylistMenuAction.rename),
      ),
      if (!fromList)
        SheetAction(icon: AppIcons.msEdit, label: l10n.edit, onTap: pick(PlaylistMenuAction.edit)),
      SheetAction(
        icon: AppIcons.icExport,
        label: l10n.exportM3u,
        onTap: pick(PlaylistMenuAction.export),
      ),
      SheetAction(
        icon: AppIcons.msDelete,
        label: l10n.deleteLabel,
        destructive: true,
        onTap: pick(PlaylistMenuAction.delete),
      ),
    ],
  );
});

/// Creates an empty playlist.
Future<String?> showPlaylistForm(BuildContext context) =>
    showAppSheet<String>(context, (_) => const _PlaylistForm());

class _PlaylistForm extends StatefulWidget {
  const _PlaylistForm();

  @override
  State<_PlaylistForm> createState() => _PlaylistFormState();
}

class _PlaylistFormState extends State<_PlaylistForm> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _create() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    return Column(
      children: [
        SheetHeader(
          leading: const SheetIconTile(AppIcons.msPlaylistAdd),
          title: l10n.addCustomPlaylist,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            spacing: 16,
            children: [
              TextField(
                controller: _name,
                autofocus: true,
                onSubmitted: (_) => _create(),
                decoration: InputDecoration(
                  labelText: l10n.playlistName,
                  hintText: l10n.specifyPlaylistName,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              ValueListenableBuilder(
                valueListenable: _name,
                builder: (_, value, _) => FilledButton.icon(
                  onPressed: value.text.trim().isEmpty ? null : _create,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: shape,
                  ),
                  icon: const AppIcon(AppIcons.msAdd, size: 20),
                  label: Text(l10n.btnCreate),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Sleep timer and playback speed.
Future<void> showPlaybackOptions(BuildContext context) =>
    showAppSheet(context, (_) => const _PlaybackOptions());

class _PlaybackOptions extends StatelessWidget {
  const _PlaybackOptions();

  static const _sleepMinutes = [15, 30, 45, 60, 90];
  static const _speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final player = AppScope.of(context).player;
    final timer = player.sleepTimer;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final speedText = speedLabel(player.speed);
        return Column(
          children: [
            _section(
              context,
              icon: AppIcons.msBedtime,
              title: l10n.sleepTimer,
              status: switch (timer.mode) {
                SleepTimerMode.counting => StreamBuilder(
                  stream: Stream<void>.periodic(const Duration(seconds: 1)),
                  builder: (_, _) =>
                      Text(l10n.sleepTimerStopsIn(formatTime(timer.remainingMs ?? 0))),
                ),
                SleepTimerMode.endOfTrack => Text(l10n.sleepTimerAfterSongActive),
                SleepTimerMode.off => null,
              },
              children: timer.mode == SleepTimerMode.off
                  ? [
                      for (final minutes in _sleepMinutes)
                        _chip(
                          l10n.sleepTimerMinutes(minutes),
                          onSelected: () => timer.start(minutes),
                        ),
                      _chip(l10n.sleepTimerEndOfSong, onSelected: timer.stopAfterCurrentTrack),
                    ]
                  : [
                      if (timer.mode == SleepTimerMode.counting)
                        FilledButton.tonal(
                          onPressed: () => timer.extend(10),
                          child: Text(l10n.sleepTimerAdd10),
                        ),
                      TextButton(onPressed: timer.cancel, child: Text(l10n.sleepTimerOff)),
                    ],
            ),
            const SheetDivider(),
            _section(
              context,
              icon: AppIcons.msSpeed,
              title: l10n.playbackSpeed,
              status: Text(speedText),
              children: [
                for (final speed in _speeds)
                  _chip(
                    speedLabel(speed),
                    selected: (speed - player.speed).abs() < 0.01,
                    onSelected: () => player.setSpeed(speed),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _chip(String label, {bool selected = false, required VoidCallback onSelected}) =>
      FilterChip(
        label: Text(label),
        selected: selected,
        shape: const StadiumBorder(),
        onSelected: (_) => onSelected(),
      );

  Widget _section(
    BuildContext context, {
    required String icon,
    required String title,
    required Widget? status,
    required List<Widget> children,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 14,
          children: [
            SheetIconTile(icon, size: 44),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleMedium),
                if (status != null)
                  DefaultTextStyle.merge(
                    style: context.text.bodyMedium?.copyWith(color: context.colors.primary),
                    child: status,
                  ),
              ],
            ),
          ],
        ),
        Wrap(spacing: 8, runSpacing: 8, children: children),
      ],
    ),
  );
}
