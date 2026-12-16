import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_info.dart';
import '../../app_services.dart';
import '../../data/app_settings.dart';
import '../../data/library/folder_library_source.dart';
import '../../l10n/l10n.dart';
import '../../platform/desktop.dart';
import '../app_shell.dart';
import '../components/design_kit.dart';
import '../components/library_tiles.dart';
import '../components/playback_settings.dart';
import '../components/settings_kit.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _languages = {
    'en': 'English',
    'es': 'Español',
    'fr': 'Français',
    'ja': '日本語',
    'zh': '中文',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final services = AppScope.of(context);
    final settings = services.settings;
    final folders = services.folders;
    final c = context.colors;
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
            title: Text(l10n.settings),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    32 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: ListenableBuilder(
                    listenable: Listenable.merge([
                      settings,
                      services.library,
                      services.android?.wallpaper,
                    ]),
                    builder: (context, _) => Column(
                      spacing: 20,
                      children: [
                        SettingsGroup(l10n.appearance, [
                          SettingsRow(
                            icon: AppIcons.msPalette,
                            title: l10n.accentColor,
                            subtitle: settings.accentColor == AppSettings.dynamicAccent
                                ? l10n.accentDynamic
                                : l10n.accentCustom,
                          ),
                          _AccentSwatches(settings, wallpaper: services.android?.wallpaper.value),
                        ]),
                        SettingsGroup(l10n.general, [
                          SettingsRow(
                            icon: AppIcons.msTranslate,
                            title: l10n.language,
                            subtitle: _languages[settings.language] ?? l10n.languageSystemDefault,
                            trailing: const RowChevron(),
                            onTap: () => _chooseLanguage(context, settings),
                          ),
                          const SettingsDivider(),
                          SettingsSwitchRow(
                            icon: AppIcons.msTab,
                            title: l10n.prefRememberLastTab,
                            subtitle: l10n.prefRememberLastTabSummary,
                            value: settings.rememberLastTab,
                            onChanged: (value) => settings.rememberLastTab = value,
                          ),
                        ]),
                        SettingsGroup(l10n.settingsSectionLibrary, [
                          if (folders != null) ...[
                            _MusicFolders(services: services, folders: folders),
                            const SettingsDivider(),
                          ],
                          SettingsSwitchRow(
                            icon: AppIcons.msLibraryMusic,
                            title: l10n.prefHideShortSongs,
                            subtitle: l10n.prefHideShortSongsSummary,
                            value: settings.hideShortSongs,
                            onChanged: (value) => settings.hideShortSongs = value,
                          ),
                        ]),
                        SettingsGroup(l10n.settingsSectionPlayback, [
                          ...transitionRows(context, settings),
                          const SettingsDivider(),
                          ...replayGainRows(context, settings),
                          if (services.android != null) ...[
                            const SettingsDivider(),
                            SettingsSwitchRow(
                              icon: AppIcons.msVibration,
                              title: l10n.prefShakeToChange,
                              subtitle: l10n.prefShakeToChangeSummary,
                              value: settings.shakeToChange,
                              onChanged: (value) => settings.shakeToChange = value,
                            ),
                          ],
                        ]),
                        SettingsGroup(l10n.backupTitle, const [BackupRows()]),
                        SettingsGroup(l10n.settingsSectionAbout, [
                          SettingsRow(
                            icon: AppIcons.msInfo,
                            title: l10n.appName,
                            subtitle: l10n.aboutVersion(appVersion),
                          ),
                          const SettingsDivider(),
                          SettingsRow(
                            icon: AppIcons.msKeyboard,
                            title: l10n.shortcutsTitle,
                            subtitle: isDesktop ? null : l10n.shortcutsSummary,
                            trailing: const RowChevron(),
                            onTap: () => _showShortcuts(context),
                          ),
                          const CrashReportRow(),
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseLanguage(BuildContext context, AppSettings settings) async {
    final l10n = L10n.of(context);
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const AppIcon(AppIcons.msTranslate),
        title: Text(l10n.language),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        content: SingleChildScrollView(
          child: RadioGroup<String>(
            groupValue: settings.language,
            onChanged: (value) => Navigator.pop(context, value),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final MapEntry(key: code, value: name) in {
                  '': l10n.languageSystemDefault,
                  ..._languages,
                }.entries)
                  RadioListTile(value: code, title: Text(name)),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel))],
      ),
    );
    if (chosen != null) settings.language = chosen;
  }

  void _showShortcuts(BuildContext context) {
    final l10n = L10n.of(context);
    final command = Platform.isMacOS ? 'Cmd' : 'Ctrl';
    final rows = [
      ('Space / K', l10n.shortcutPlayPause),
      ('$command + →  ·  Shift + N', l10n.shortcutNext),
      ('$command + ←  ·  Shift + P', l10n.shortcutPrevious),
      ('L / J', l10n.shortcutSeek),
      ('$command + F  ·  /', l10n.shortcutSearch),
      ('Esc', l10n.back),
    ];
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const AppIcon(AppIcons.msKeyboard),
        title: Text(l10n.shortcutsTitle),
        content: SingleChildScrollView(
          child: Column(
            spacing: 12,
            children: [
              for (final (keys, action) in rows)
                Row(
                  spacing: 12,
                  children: [
                    Expanded(child: Text(action)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(keys, style: context.text.labelLarge),
                    ),
                  ],
                ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.done))],
      ),
    );
  }
}

/// The desktop's music locations: the system Music folder and any the user adds.
class _MusicFolders extends StatelessWidget {
  const _MusicFolders({required this.services, required this.folders});

  final AppServices services;
  final FolderLibrarySource folders;

  Future<void> _add(BuildContext context) async {
    final l10n = L10n.of(context);
    final shell = AppShell.of(context);
    try {
      final picked = await FilePicker.pickDirectory(dialogTitle: l10n.musicFolderAdd);
      if (picked == null) return;
      switch (await folders.addFolder(picked.toFilePath())) {
        case AddFolderResult.added:
          break;
        case AddFolderResult.alreadyCovered:
          shell.showMessage(l10n.musicFolderCovered);
        case AddFolderResult.failed:
          shell.showMessage(l10n.musicFolderFailed);
      }
    } catch (error) {
      debugPrint('Could not add a folder: $error');
      shell.showMessage(l10n.musicFolderFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final scanned = services.library.scanProgress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsRow(
          icon: AppIcons.msFolder,
          title: l10n.musicFolders,
          subtitle: l10n.musicFoldersSummary,
        ),
        if (folders.systemFolder case final path?) _folder(context, l10n.musicFolderDefault, path),
        for (final location in services.settings.musicLocations)
          _folder(
            context,
            folderName(location.path),
            location.path,
            onRemove: () => folders.removeFolder(location),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 4, 16, 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TonalIconButton(
              icon: AppIcons.msAdd,
              label: l10n.musicFolderAdd,
              onPressed: () => _add(context),
            ),
          ),
        ),
        const SettingsDivider(),
        SettingsRow(
          icon: AppIcons.msSearch,
          title: l10n.libraryRescan,
          subtitle: scanned == null ? l10n.libraryRescanSummary : l10n.libraryScanning(scanned),
          trailing: scanned == null
              ? null
              : const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
          onTap: scanned == null ? () => unawaited(services.library.reload()) : null,
        ),
      ],
    );
  }

  static String folderName(String path) {
    final parts = path.replaceAll('\\', '/').split('/').where((part) => part.isNotEmpty);
    return parts.isEmpty ? path : parts.last;
  }

  Widget _folder(BuildContext context, String name, String path, {VoidCallback? onRemove}) {
    final l10n = L10n.of(context);
    final exists = Directory(path).existsSync();
    return Padding(
      padding: const EdgeInsets.only(left: 72, right: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyLarge,
                  ),
                  Tooltip(
                    message: path,
                    child: Text(
                      exists ? path : l10n.songRowSubtitle(path, l10n.musicFolderMissing),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(
                        color: exists ? context.colors.onSurfaceVariant : context.colors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (onRemove != null)
              AppIconButton(
                icon: AppIcons.msClose,
                label: l10n.musicFolderRemove(name),
                iconSize: 20,
                color: context.colors.onSurfaceVariant,
                onPressed: onRemove,
              ),
          ],
        ),
      ),
    );
  }
}

class _AccentSwatches extends StatelessWidget {
  const _AccentSwatches(this.settings, {this.wallpaper});

  final AppSettings settings;

  /// Offers "match the wallpaper" when it is known.
  final int? wallpaper;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(72, 0, 16, 14),
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        if (wallpaper != null)
          _swatch(
            context,
            Color(wallpaper!),
            settings.accentColor == AppSettings.dynamicAccent,
            () => settings.accentColor = AppSettings.dynamicAccent,
            label: L10n.of(context).accentDynamic,
          ),
        for (final accent in accentSchemes.keys)
          _swatch(context, Color(accent), settings.accentColor == accent, () {
            settings.accentColor = accent;
          }),
      ],
    ),
  );

  /// A swatch with a [label] is the wallpaper's: it shows all colours in a circle.
  Widget _swatch(
    BuildContext context,
    Color color,
    bool selected,
    VoidCallback onTap, {
    String? label,
  }) {
    final check = color.computeLuminance() > 0.5 ? Colors.black : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Container(
        width: 40,
        height: 40,
        padding: EdgeInsets.all(selected ? 4 : 0),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: selected ? Border.all(width: 2, color: context.colors.onSurface) : null,
        ),
        child: Material(
          color: color,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: label == null
                ? null
                : BoxDecoration(
                    gradient: SweepGradient(
                      colors: [
                        for (final accent in accentSchemes.keys) Color(accent),
                        Color(accentSchemes.keys.first),
                      ],
                    ),
                  ),
            child: InkWell(
              onTap: onTap,
              child: selected
                  ? Center(child: AppIcon(AppIcons.msCheck, size: 18, color: check))
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
