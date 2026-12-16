import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/app_settings.dart';
import '../../data/backup/backup.dart';
import '../../data/tags/replay_gain.dart';
import '../../l10n/l10n.dart';
import '../../platform/android_bridge.dart';
import '../../platform/desktop.dart';
import '../../playback/transitions.dart';
import '../app_shell.dart';
import '../theme/app_icons.dart';
import 'design_kit.dart';
import 'library_tiles.dart';
import 'settings_kit.dart';

/// Choices under a row, in line with its text.
class _Choices<T extends Object> extends StatelessWidget {
  const _Choices({required this.options, required this.selected, required this.onChosen});

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChosen;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(72, 0, 16, 12),
    child: SegmentedButton<T>(
      showSelectedIcon: false,
      segments: [
        for (final MapEntry(key: value, value: label) in options.entries)
          ButtonSegment(
            value: value,
            label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
      selected: {selected},
      onSelectionChanged: (chosen) => onChosen(chosen.single),
    ),
  );
}

/// How songs hand over to each other.
List<Widget> transitionRows(BuildContext context, AppSettings settings) {
  final l10n = L10n.of(context);
  final mode = settings.transitionMode;
  return [
    SettingsRow(
      icon: AppIcons.msSwapHoriz,
      title: l10n.prefTransitions,
      subtitle: switch (mode) {
        TransitionMode.off => l10n.prefTransitionsOffSummary,
        TransitionMode.fade => l10n.prefTransitionsFadeSummary,
        TransitionMode.crossfade => l10n.prefTransitionsCrossfadeSummary,
      },
    ),
    _Choices(
      options: {
        TransitionMode.off: l10n.transitionOff,
        TransitionMode.fade: l10n.transitionFade,
        TransitionMode.crossfade: l10n.transitionCrossfade,
      },
      selected: mode,
      onChosen: (value) => settings.transitionMode = value,
    ),
    if (mode != TransitionMode.off) _TransitionLength(settings),
    if (mode == TransitionMode.crossfade) ...[
      const SettingsDivider(),
      SettingsSwitchRow(
        icon: AppIcons.msAlbum,
        title: l10n.prefGaplessAlbums,
        subtitle: l10n.prefGaplessAlbumsSummary,
        value: settings.gaplessAlbums,
        onChanged: (value) => settings.gaplessAlbums = value,
      ),
    ],
  ];
}

class _TransitionLength extends StatefulWidget {
  const _TransitionLength(this.settings);

  final AppSettings settings;

  @override
  State<_TransitionLength> createState() => _TransitionLengthState();
}

class _TransitionLengthState extends State<_TransitionLength> {
  double? _dragged;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final value = _dragged ?? widget.settings.transitionSeconds.toDouble();
    final text = l10n.transitionSeconds(value.round());
    return Padding(
      padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
      child: Row(
        children: [
          Text(l10n.prefTransitionLength),
          Expanded(
            child: Slider(
              min: transitionSecondsMin.toDouble(),
              max: transitionSecondsMax.toDouble(),
              divisions: transitionSecondsMax - transitionSecondsMin,
              value: value,
              semanticFormatterCallback: (value) => l10n.transitionSeconds(value.round()),
              onChanged: (value) => setState(() => _dragged = value),
              onChangeEnd: (value) {
                _dragged = null;
                widget.settings.transitionSeconds = value.round();
              },
            ),
          ),
          Text(text),
        ],
      ),
    );
  }
}

List<Widget> replayGainRows(BuildContext context, AppSettings settings) {
  final l10n = L10n.of(context);
  return [
    SettingsRow(
      icon: AppIcons.msVolumeDown,
      title: l10n.prefReplayGain,
      subtitle: l10n.prefReplayGainSummary,
    ),
    _Choices(
      options: {
        ReplayGainMode.off: l10n.replayGainOff,
        ReplayGainMode.track: l10n.replayGainTrack,
        ReplayGainMode.album: l10n.replayGainAlbum,
      },
      selected: settings.replayGainMode,
      onChosen: (value) => settings.replayGainMode = value,
    ),
  ];
}

/// Saving the user's data to a file and getting it back.
class BackupRows extends StatefulWidget {
  const BackupRows({super.key});

  @override
  State<BackupRows> createState() => _BackupRowsState();
}

class _BackupRowsState extends State<BackupRows> {
  static const _maxBytes = 64 * 1024 * 1024;

  bool _working = false;

  /// Runs [task] and shows the message it returns, if any.
  Future<void> _run(Future<String?> Function(AppServices services, L10n l10n) task) async {
    if (_working) return;
    setState(() => _working = true);
    final l10n = L10n.of(context);
    String? message;
    try {
      message = await task(AppScope.of(context), l10n);
    } catch (error) {
      debugPrint('Backup failed: $error');
      message = l10n.backupFailed;
    }
    if (!mounted) return;
    setState(() => _working = false);
    if (message == null) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const AppIcon(AppIcons.msSettingsBackupRestore),
        title: Text(l10n.backupTitle),
        content: Text(message!),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.dismiss))],
      ),
    );
  }

  Future<String?> _export(AppServices services, L10n l10n) async {
    final backup = await services.backup.export();
    final saved = await FilePicker.saveFile(
      dialogTitle: l10n.backupExport,
      fileName: BackupManager.suggestedFileName(DateTime.now()),
      bytes: Uint8List.fromList(utf8.encode(backup.text)),
      mimeType: 'application/json',
    );
    return saved == null ? null : l10n.backupDone(backup.favourites, backup.playlists);
  }

  Future<String?> _restore(AppServices services, L10n l10n) async {
    final onAndroid = defaultTargetPlatform == TargetPlatform.android;
    final file = await FilePicker.pickFile(
      dialogTitle: l10n.backupImport,
      type: onAndroid ? FileType.any : FileType.custom,
      allowedExtensions: onAndroid ? null : const ['json'],
    );
    if (file == null) return null;
    if ((await file.length() ?? 0) > _maxBytes) return l10n.backupInvalidFile;
    try {
      final result = await services.backup.restore(
        utf8.decode(await file.xFile.readAsBytes(), allowMalformed: true),
      );
      return [
        l10n.restoreDone(result.favourites, result.playlists, result.playlistSongs),
        if (result.lyrics > 0) l10n.restoreLyrics(result.lyrics),
        if (result.missingSongs > 0) l10n.restoreMissing(result.missingSongs),
      ].join(' ');
    } on FormatException {
      return l10n.backupInvalidFile;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Column(
      children: [
        SettingsRow(
          icon: AppIcons.msCloudUpload,
          title: l10n.backupExport,
          subtitle: l10n.backupDescription,
          onTap: _working ? null : () => _run(_export),
          trailing: _working
              ? const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const RowChevron(),
        ),
        const SettingsDivider(),
        SettingsRow(
          icon: AppIcons.msSettingsBackupRestore,
          title: l10n.backupImport,
          subtitle: l10n.backupImportSummary,
          onTap: _working ? null : () => _run(_restore),
          trailing: const RowChevron(),
        ),
      ],
    );
  }
}

/// Only there after BMusic has crashed: lets the user send the report to someone, or drop it.
class CrashReportRow extends StatefulWidget {
  const CrashReportRow({super.key});

  @override
  State<CrashReportRow> createState() => _CrashReportRowState();
}

class _CrashReportRowState extends State<CrashReportRow> {
  late final _reporter = AppScope.of(context).crashReporter;
  late String? _report = _reporter?.lastReport;

  Future<void> _share(L10n l10n) async {
    final report = _report!;
    if (!isDesktop) {
      return AndroidBridge.shareText(
        report,
        subject: l10n.crashReportSubject,
        title: l10n.crashReportShare,
      );
    }
    final shell = AppShell.of(context);
    await Clipboard.setData(ClipboardData(text: report));
    shell.showMessage(l10n.crashReportCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    if (_report == null) return const SizedBox.shrink();
    return Column(
      children: [
        const SettingsDivider(),
        SettingsRow(
          icon: AppIcons.msBugReport,
          title: l10n.crashReportTitle,
          subtitle: isDesktop ? l10n.crashReportSummaryDesktop : l10n.crashReportSummary,
          onTap: () => _share(l10n),
          trailing: AppIconButton(
            icon: AppIcons.msClose,
            label: l10n.crashReportDismiss,
            onPressed: () {
              _reporter!.clear();
              setState(() => _report = null);
            },
          ),
        ),
      ],
    );
  }
}
