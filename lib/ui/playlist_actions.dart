import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../app_services.dart';
import '../data/models/media_source.dart';
import '../data/models/song.dart';
import '../data/playlists/playlist_transfer.dart';
import '../data/user_data.dart';
import '../l10n/l10n.dart';
import 'app_shell.dart';
import 'app_shell_controller.dart';
import 'components/design_kit.dart';
import 'components/sheets.dart';

const _maxM3uBytes = 4 * 1024 * 1024;

/// A playlist's songs, in the live library's version where there is one.
Future<List<Song>> loadPlaylistSongs(AppServices services, int id) async => [
  for (final song in await services.userData.playlistSongs(id))
    services.library.songById(song.id) ?? song,
];

/// Opens a playlist's menu and carries out the choice. Choices that only make sense on the
/// playlist's own page are handed to [onEdit].
Future<void> openPlaylistMenu(
  BuildContext context,
  Playlist playlist, {
  required bool fromList,
  VoidCallback? onEdit,
  VoidCallback? onDeleted,
}) async {
  final services = AppScope.of(context);
  final shell = AppShell.of(context);
  final l10n = L10n.of(context);
  final source = MediaSource.playlist(playlist.id);
  final action = await showPlaylistMenu(context, playlist, fromList: fromList);
  if (action == null || !context.mounted) return;
  switch (action) {
    case PlaylistMenuAction.play:
      final songs = await loadPlaylistSongs(services, playlist.id);
      services.player.playSongs(songs, shuffle: false, source: source);
    case PlaylistMenuAction.shuffle:
      final songs = await loadPlaylistSongs(services, playlist.id);
      services.player.shuffleSongs(songs, source: source);
    case PlaylistMenuAction.addSongs:
      shell.open(AddSongsRoute(playlist.id));
    case PlaylistMenuAction.open:
      shell.open(PlaylistRoute.custom(playlist.id));
    case PlaylistMenuAction.edit:
      onEdit?.call();
    case PlaylistMenuAction.rename:
      final name = await askPlaylistName(
        context,
        title: l10n.renamePlaylist,
        confirm: l10n.save,
        initial: playlist.name,
      );
      if (name != null) await services.userData.renamePlaylist(playlist.id, name);
    case PlaylistMenuAction.export:
      await _export(services, shell, l10n, playlist);
    case PlaylistMenuAction.delete:
      final confirmed = await confirmAction(
        context,
        title: l10n.deleteConfirmationTitle,
        message: l10n.deletePlaylistMessage(playlist.name),
        confirm: l10n.deleteLabel,
      );
      if (!confirmed) return;
      onDeleted?.call();
      await services.userData.deletePlaylist(playlist.id);
  }
}

Future<void> _export(
  AppServices services,
  AppShellController shell,
  L10n l10n,
  Playlist playlist,
) async {
  try {
    final text = await services.transfer.exportM3u(playlist.id);
    final saved = await FilePicker.saveFile(
      dialogTitle: l10n.exportM3u,
      fileName: PlaylistTransfer.suggestedFileName(playlist.name),
      bytes: Uint8List.fromList(utf8.encode(text)),
      mimeType: 'audio/x-mpegurl',
    );
    if (saved != null) shell.showMessage(l10n.m3uExported);
  } catch (error) {
    debugPrint('M3U export failed: $error');
    shell.showMessage(l10n.m3uFailed);
  }
}

/// Lets the user pick an M3U file and turns it into a playlist.
Future<void> importPlaylist(BuildContext context) async {
  final services = AppScope.of(context);
  final shell = AppShell.of(context);
  final l10n = L10n.of(context);
  try {
    // Android files .m3u under several MIME types, so let it offer everything.
    final onAndroid = defaultTargetPlatform == TargetPlatform.android;
    final file = await FilePicker.pickFile(
      dialogTitle: l10n.importM3u,
      type: onAndroid ? FileType.any : FileType.custom,
      allowedExtensions: onAndroid ? null : const ['m3u', 'm3u8'],
    );
    if (file == null) return;
    if ((await file.length() ?? 0) > _maxM3uBytes) {
      shell.showMessage(l10n.m3uInvalidFile);
      return;
    }
    final result = await services.transfer.importM3u(
      await file.xFile.readAsBytes(),
      p.basenameWithoutExtension(file.name),
    );
    if (result == null) {
      shell.showMessage(l10n.m3uInvalidFile);
    } else if (result.added == 0) {
      shell.showMessage(l10n.m3uNoSongsFound);
    } else {
      final missing = result.missing > 0 ? ' ${l10n.m3uMissing(result.missing)}' : '';
      shell.showMessage('${l10n.m3uImported(result.added, result.playlistName)}$missing');
    }
  } catch (error) {
    debugPrint('M3U import failed: $error');
    shell.showMessage(l10n.m3uFailed);
  }
}
