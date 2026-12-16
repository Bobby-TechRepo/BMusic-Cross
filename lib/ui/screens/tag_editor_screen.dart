import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/models/song.dart';
import '../../data/tags/audio_tags.dart';
import '../../data/tags/tag_editor.dart';
import '../../l10n/l10n.dart';
import '../app_shell.dart';
import '../components/design_kit.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';

/// Edits the tags inside a song's file: texts, lyrics and the cover.
class TagEditorScreen extends StatefulWidget {
  const TagEditorScreen({super.key, required this.songId});

  final int songId;

  @override
  State<TagEditorScreen> createState() => _TagEditorScreenState();
}

enum _State { loading, failed, unsupported, ready, saving }

class _TagEditorScreenState extends State<TagEditorScreen> {
  late final AppServices _services = AppScope.of(context);
  final _fields = {for (final field in TagField.values) field: TextEditingController()};
  late final Listenable _typing = Listenable.merge(_fields.values);

  _State _state = _State.loading;
  Song? _song;
  Map<TagField, String> _original = const {};
  TagPicture? _picture;
  bool _pictureChanged = false;
  String? _error;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final song = _song = _services.library.songById(widget.songId);
    if (song == null || !TagEditor.canEdit(song)) {
      return setState(() => _state = song == null ? _State.failed : _State.unsupported);
    }
    try {
      final tags = await _services.tagEditor.read(song);
      if (!mounted) return;
      _original = {
        for (final field in TagField.values) field: tags[field].replaceAll('\r\n', '\n').trim(),
        // Without a title tag, the file name is what people see.
        if (tags[TagField.title].isEmpty) TagField.title: song.title,
      };
      for (final MapEntry(key: field, value: text) in _original.entries) {
        _fields[field]!.text = text;
      }
      setState(() {
        _picture = tags.picture;
        _state = _State.ready;
      });
    } catch (error) {
      debugPrint('Could not read tags of ${song.path}: $error');
      if (mounted) setState(() => _state = _State.failed);
    }
  }

  Map<TagField, String> get _changes => {
    for (final MapEntry(key: field, value: controller) in _fields.entries)
      if (controller.text.trim() != _original[field]) field: controller.text.trim(),
  };

  bool get _dirty => _state == _State.ready && (_pictureChanged || _changes.isNotEmpty);

  Map<TagField, TagProblem> get _problems => {
    for (final MapEntry(key: field, value: controller) in _fields.entries)
      // A strange value that was already in the file only matters once it is touched.
      if (controller.text.trim() != _original[field] || field == TagField.title)
        field: ?tagProblem(field, controller.text),
  };

  Future<void> _pickPicture() async {
    final l10n = L10n.of(context);
    final shell = AppShell.of(context);
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: l10n.tagChangePicture,
        type: FileType.image,
      );
      if (file == null) return;
      final picture = await prepareCover(await file.xFile.readAsBytes());
      if (!mounted) return;
      if (picture == null) return shell.showMessage(l10n.errorUnexpected);
      setState(() {
        _picture = picture;
        _pictureChanged = true;
      });
    } catch (error) {
      debugPrint('Could not open the picture: $error');
      shell.showMessage(l10n.errorUnexpected);
    }
  }

  Future<void> _save() async {
    final l10n = L10n.of(context);
    final shell = AppShell.of(context);
    final navigator = Navigator.of(context);
    final edit = TagEdit(text: _changes, changePicture: _pictureChanged, picture: _picture);
    setState(() {
      _state = _State.saving;
      _error = null;
    });
    String? error;
    try {
      if (await _services.tagEditor.save(_song!, edit) == SaveTagsResult.denied) {
        error = l10n.tagEditorPermissionDenied;
      }
    } catch (problem) {
      debugPrint('Could not save tags of ${_song!.path}: $problem');
      error = '$problem';
    }
    if (!mounted) return;
    if (error != null) {
      return setState(() {
        _state = _State.ready;
        _error = error;
      });
    }
    // Nothing is unsaved any more, so leaving needs no question.
    setState(() {
      _original = {..._original, ...edit.text};
      _pictureChanged = false;
      _state = _State.ready;
    });
    shell.showMessage(l10n.tagEditorSaved);
    navigator.pop();
  }

  Future<void> _confirmDiscard() async {
    final l10n = L10n.of(context);
    final navigator = Navigator.of(context);
    final discard = await confirmAction(
      context,
      title: l10n.tagEditorDiscardTitle,
      message: l10n.tagEditorDiscardBody,
      confirm: l10n.tagEditorDiscard,
      cancel: l10n.tagEditorKeepEditing,
    );
    if (!discard || !mounted) return;
    setState(() => _state = _State.failed); // No longer dirty.
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final c = context.colors;
    return ListenableBuilder(
      listenable: _typing,
      builder: (context, _) {
        final saving = _state == _State.saving;
        return PopScope(
          canPop: !_dirty && !saving,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !saving) _confirmDiscard();
          },
          child: Scaffold(
            backgroundColor: c.surfaceContainerLow,
            appBar: AppBar(
              backgroundColor: c.surfaceContainerLow,
              leading: AppIconButton(
                icon: AppIcons.msArrowBack,
                label: l10n.back,
                onPressed: () => Navigator.maybePop(context),
              ),
              title: Text(l10n.tagEditorTitle),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: saving
                      ? const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : FilledButton(
                          onPressed: _dirty && _problems.isEmpty ? _save : null,
                          child: Text(l10n.tagEditorSave),
                        ),
                ),
              ],
            ),
            body: switch (_state) {
              _State.loading => const Center(child: CircularProgressIndicator()),
              _State.unsupported => _message(l10n.tagEditorUnsupported),
              _State.failed => _message(l10n.tagEditorReadFailed),
              _State.ready || _State.saving => _form(context, l10n, enabled: !saving),
            },
          ),
        );
      },
    );
  }

  Widget _message(String text) => Padding(
    padding: const EdgeInsets.all(32),
    child: Text(text, style: context.text.bodyLarge),
  );

  Widget _form(BuildContext context, L10n l10n, {required bool enabled}) {
    final problems = _problems;
    Widget field(TagField field, String label, {bool number = false, int lines = 1}) => TextField(
      controller: _fields[field],
      enabled: enabled,
      minLines: lines,
      maxLines: lines == 1 ? 1 : 12,
      keyboardType: number ? TextInputType.datetime : null,
      decoration: InputDecoration(
        labelText: label,
        alignLabelWithHint: lines > 1,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        errorMaxLines: 3,
        errorText: switch (problems[field]) {
          TagProblem.notAYear => l10n.tagErrorYear,
          TagProblem.notANumber => l10n.tagErrorNumber,
          TagProblem.titleRequired => l10n.tagErrorTitle,
          null => null,
        },
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              _cover(l10n, enabled: enabled),
              if (_error case final error?)
                Semantics(
                  liveRegion: true,
                  child: Material(
                    color: context.colors.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        l10n.tagEditorSaveFailed(error),
                        style: TextStyle(color: context.colors.onErrorContainer),
                      ),
                    ),
                  ),
                ),
              field(TagField.title, l10n.tagTitle),
              field(TagField.artist, l10n.tagArtist),
              field(TagField.album, l10n.tagAlbum),
              field(TagField.albumArtist, l10n.tagAlbumArtist),
              field(TagField.genre, l10n.tagGenre),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(flex: 13, child: field(TagField.year, l10n.tagYear, number: true)),
                  Expanded(flex: 10, child: field(TagField.track, l10n.tagTrack, number: true)),
                  Expanded(flex: 10, child: field(TagField.disc, l10n.tagDisc, number: true)),
                ],
              ),
              field(TagField.lyrics, l10n.tagLyrics, lines: 4),
              SelectableText(
                _song!.path,
                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cover(L10n l10n, {required bool enabled}) => Row(
    spacing: 16,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: switch (_picture) {
          final picture? => Image.memory(
            picture.bytes,
            width: 128,
            height: 128,
            cacheWidth: 384,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _noCover,
          ),
          null => _noCover,
        },
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: enabled ? _pickPicture : null,
              icon: const AppIcon(AppIcons.msImage, size: 18),
              label: Text(l10n.tagChangePicture),
            ),
            if (_picture != null)
              OutlinedButton.icon(
                onPressed: enabled
                    ? () => setState(() {
                        _picture = null;
                        _pictureChanged = true;
                      })
                    : null,
                icon: const AppIcon(AppIcons.msHideImage, size: 18),
                label: Text(l10n.tagRemovePicture),
              ),
          ],
        ),
      ),
    ],
  );

  static const _noCover = IconTile(AppIcons.msAlbum, size: 128, radius: 20, iconSize: 48);
}
