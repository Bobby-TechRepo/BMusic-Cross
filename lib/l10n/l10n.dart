// Generated from the Android app's strings.xml files (plus the desktop-only strings).
// ignore_for_file: lines_longer_than_80_chars

import 'package:flutter/widgets.dart';

/// The app's text in five languages, under the same names as the Android resources.
class L10n {
  const L10n(this.languageCode);

  final String languageCode;

  static const supportedLanguages = ['en', 'es', 'fr', 'ja', 'zh'];

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  static L10n of(BuildContext context) => Localizations.of<L10n>(context, L10n) ?? const L10n('en');

  String _s(String key) => _strings[languageCode]?[key] ?? _strings['en']![key]!;

  String _f(String key, List<Object> args) => _format(_s(key), args);

  String _p(String key, int count, List<Object> args) {
    final forms = _plurals[languageCode]?[key] ?? _plurals['en']![key]!;
    final one = languageCode == 'fr' ? count <= 1 : count == 1;
    return _format((one ? forms['one'] : null) ?? forms['other']!, args);
  }

  static final _placeholder = RegExp(r'%(?:(\d+)\$)?([sd%])');

  static String _format(String text, List<Object> args) {
    var next = 0;
    return text.replaceAllMapped(_placeholder, (match) {
      if (match[2] == '%') return '%';
      final index = match[1] == null ? next++ : int.parse(match[1]!) - 1;
      return '${args[index]}';
    });
  }

  String get appName => _s('app_name');
  String get initializing => _s('initializing');
  String get fetchingSongs => _s('fetching_songs');
  String get unknown => _s('unknown');
  String get back => _s('back');
  String get cancel => _s('cancel');
  String get save => _s('save');
  String get play => _s('play');
  String get shuffle => _s('shuffle');
  String get edit => _s('edit');
  String get deleteLabel => _s('delete');
  String get remove => _s('remove');
  String get rename => _s('rename');
  String get open => _s('open');
  String get addSongs => _s('add_songs');
  String get confirm => _s('confirm');
  String get dismiss => _s('dismiss');
  String get navPlaylists => _s('nav_playlists');
  String get navSongs => _s('nav_songs');
  String get navAlbums => _s('nav_albums');
  String get navArtists => _s('nav_artists');
  String get settings => _s('settings');
  String get appearance => _s('appearance');
  String get accentColor => _s('accent_color');
  String get general => _s('general');
  String get language => _s('language');
  String get langEnglish => _s('lang_english');
  String get langJapanese => _s('lang_japanese');
  String get langSpanish => _s('lang_spanish');
  String get langFrench => _s('lang_french');
  String get langChinese => _s('lang_chinese');
  String get prefRememberLastTab => _s('pref_remember_last_tab');
  String get prefHideShortSongs => _s('pref_hide_short_songs');
  String get prefShakeToChange => _s('pref_shake_to_change');
  String get prefSoundFade => _s('pref_sound_fade');
  String get nowPlaying => _s('now_playing');
  String get queue => _s('queue');
  String get equalizer => _s('equalizer');
  String get playlistFavourites => _s('playlist_favourites');
  String get playlistRecentlyAdded => _s('playlist_recently_added');
  String get playlistMostPlayed => _s('playlist_most_played');
  String get playlistRecentlyPlayed => _s('playlist_recently_played');
  String get customPlaylists => _s('custom_playlists');
  String get searchSongs => _s('search_songs');
  String songsCount(Object a) => _f('songs_count', [a]);
  String playlistDetails(Object a, Object b) => _f('playlist_details', [a, b]);
  String get createPlaylist => _s('create_playlist');
  String get addCustomPlaylist => _s('add_custom_playlist');
  String get playlistName => _s('playlist_name');
  String get specifyPlaylistName => _s('specify_playlist_name');
  String get btnCreate => _s('btn_create');
  String songSCount(Object a) => _f('song_s_count', [a]);
  String artistAlbumDetails(Object a, Object b) => _f('artist_album_details', [a, b]);
  String get playAll => _s('play_all');
  String get filterSongList => _s('filter_song_list');
  String selectedCount(Object a) => _f('selected_count', [a]);
  String artistLabel(Object a) => _f('artist_label', [a]);
  String albumLabel(Object a) => _f('album_label', [a]);
  String songDetailLabel(Object a, Object b) => _f('song_detail_label', [a, b]);
  String get errorUnexpected => _s('error_unexpected');
  String errorAlbumNotFound(Object a) => _f('error_album_not_found', [a]);
  String errorArtistNotFound(Object a) => _f('error_artist_not_found', [a]);
  String get errorStoragePermission => _s('error_storage_permission');
  String get deleteConfirmationTitle => _s('delete_confirmation_title');
  String deletePlaylistMessage(Object a) => _f('delete_playlist_message', [a]);
  String get libraryRoot => _s('library_root');
  String get songsBrowsable => _s('songs_browsable');
  String get albumsBrowsable => _s('albums_browsable');
  String get artistsBrowsable => _s('artists_browsable');
  String get permissionTitle => _s('permission_title');
  String get permissionBody => _s('permission_body');
  String get permissionGrant => _s('permission_grant');
  String get openSettings => _s('open_settings');
  String get retry => _s('retry');
  String get errorTitle => _s('error_title');
  String get libraryEmptyTitle => _s('library_empty_title');
  String get libraryEmptyBody => _s('library_empty_body');
  String errorCannotPlay(Object a) => _f('error_cannot_play', [a]);
  String get errorCannotPlayGeneric => _s('error_cannot_play_generic');
  String get playerUnavailable => _s('player_unavailable');
  String get cdPlay => _s('cd_play');
  String get cdPause => _s('cd_pause');
  String get cdNext => _s('cd_next');
  String get cdPrevious => _s('cd_previous');
  String get cdForward => _s('cd_forward');
  String get cdRewind => _s('cd_rewind');
  String get accentDynamic => _s('accent_dynamic');
  String get addToFavourites => _s('add_to_favourites');
  String get removeFromFavourites => _s('remove_from_favourites');
  String get addToPlaylist => _s('add_to_playlist');
  String get addToQueue => _s('add_to_queue');
  String addedToPlaylist(Object a) => _f('added_to_playlist', [a]);
  String addedToQueue(Object a) => _f('added_to_queue', [a]);
  String playingNext(Object a) => _f('playing_next', [a]);
  String get playNext => _s('play_next');
  String get goToAlbum => _s('go_to_album');
  String get goToArtist => _s('go_to_artist');
  String get share => _s('share');
  String get removeFromPlaylist => _s('remove_from_playlist');
  String get newPlaylist => _s('new_playlist');
  String get renamePlaylist => _s('rename_playlist');
  String get noCustomPlaylists => _s('no_custom_playlists');
  String get selectAll => _s('select_all');
  String get saveAsPlaylist => _s('save_as_playlist');
  String savedAsPlaylist(Object a) => _f('saved_as_playlist', [a]);
  String get clearQueue => _s('clear_queue');
  String get clearQueueMessage => _s('clear_queue_message');
  String get search => _s('search');
  String get searchLibraryHint => _s('search_library_hint');
  String searchNoResults(Object a) => _f('search_no_results', [a]);
  String get clearSearch => _s('clear_search');
  String sortBy(Object a) => _f('sort_by', [a]);
  String get sortTitle => _s('sort_title');
  String get sortArtist => _s('sort_artist');
  String get sortAlbum => _s('sort_album');
  String get sortDateAdded => _s('sort_date_added');
  String get sortDuration => _s('sort_duration');
  String get playingTab => _s('playing_tab');
  String get languageSystemDefault => _s('language_system_default');
  String get cdNowPlaying => _s('cd_now_playing');
  String get cdSongOptions => _s('cd_song_options');
  String get cdRemoveFromQueue => _s('cd_remove_from_queue');
  String get cdReorder => _s('cd_reorder');
  String get cdRepeatOff => _s('cd_repeat_off');
  String get cdRepeatAll => _s('cd_repeat_all');
  String get cdRepeatOne => _s('cd_repeat_one');
  String get cdShuffleOn => _s('cd_shuffle_on');
  String get cdShuffleOff => _s('cd_shuffle_off');
  String get playbackSpeed => _s('playback_speed');
  String get sleepTimer => _s('sleep_timer');
  String get sleepTimerOn => _s('sleep_timer_on');
  String sleepTimerStopsIn(Object a) => _f('sleep_timer_stops_in', [a]);
  String get sleepTimerAdd10 => _s('sleep_timer_add_10');
  String get sleepTimerOff => _s('sleep_timer_off');
  String get sleepTimerAfterSongActive => _s('sleep_timer_after_song_active');
  String sleepTimerMinutes(Object a) => _f('sleep_timer_minutes', [a]);
  String get sleepTimerEndOfSong => _s('sleep_timer_end_of_song');
  String get soundEffects => _s('sound_effects');
  String get effectsUnsupported => _s('effects_unsupported');
  String get bassBoost => _s('bass_boost');
  String get virtualizer => _s('virtualizer');
  String get loudnessBoost => _s('loudness_boost');
  String percentValue(Object a) => _f('percent_value', [a]);
  String get statsTitle => _s('stats_title');
  String get statsPeriodWeek => _s('stats_period_week');
  String get statsPeriodMonth => _s('stats_period_month');
  String get statsPeriodAll => _s('stats_period_all');
  String get statsPlays => _s('stats_plays');
  String get statsTime => _s('stats_time');
  String get statsSongs => _s('stats_songs');
  String get statsTopSongs => _s('stats_top_songs');
  String get statsTopArtists => _s('stats_top_artists');
  String get statsEmpty => _s('stats_empty');
  String statsHoursMinutes(Object a, Object b) => _f('stats_hours_minutes', [a, b]);
  String get backupTitle => _s('backup_title');
  String get backupDescription => _s('backup_description');
  String get backupExport => _s('backup_export');
  String get backupImport => _s('backup_import');
  String backupDone(Object a, Object b) => _f('backup_done', [a, b]);
  String get backupInvalidFile => _s('backup_invalid_file');
  String get backupFailed => _s('backup_failed');
  String restoreDone(Object a, Object b, Object c) => _f('restore_done', [a, b, c]);
  String get lyrics => _s('lyrics');
  String get lyricsNothingPlaying => _s('lyrics_nothing_playing');
  String get lyricsNone => _s('lyrics_none');
  String get lyricsNoneHint => _s('lyrics_none_hint');
  String get lyricsImport => _s('lyrics_import');
  String get lyricsReplace => _s('lyrics_replace');
  String get lyricsRemoveImported => _s('lyrics_remove_imported');
  String get lyricsImportFailed => _s('lyrics_import_failed');
  String get playlistRediscover => _s('playlist_rediscover');
  String get playlistNeverPlayed => _s('playlist_never_played');
  String get widgetName => _s('widget_name');
  String get widgetDescription => _s('widget_description');
  String get widgetIdle => _s('widget_idle');
  String get prefReplayGain => _s('pref_replay_gain');
  String get prefReplayGainSummary => _s('pref_replay_gain_summary');
  String get replayGainOff => _s('replay_gain_off');
  String get replayGainTrack => _s('replay_gain_track');
  String get replayGainAlbum => _s('replay_gain_album');
  String get playlistsBrowsable => _s('playlists_browsable');
  String get exportM3u => _s('export_m3u');
  String get importM3u => _s('import_m3u');
  String get m3uExported => _s('m3u_exported');
  String get m3uInvalidFile => _s('m3u_invalid_file');
  String get m3uNoSongsFound => _s('m3u_no_songs_found');
  String get m3uFailed => _s('m3u_failed');
  String get effectsKnobHint => _s('effects_knob_hint');
  String get searchFilterAll => _s('search_filter_all');
  String get searchFilterSongs => _s('search_filter_songs');
  String get searchFilterAlbums => _s('search_filter_albums');
  String get searchFilterArtists => _s('search_filter_artists');
  String get searchFilterPlaylists => _s('search_filter_playlists');
  String searchFilterCount(Object a, Object b) => _f('search_filter_count', [a, b]);
  String get searchTopResult => _s('search_top_result');
  String get searchSeeAll => _s('search_see_all');
  String get searchRecent => _s('search_recent');
  String get searchClearHistory => _s('search_clear_history');
  String get searchEmptyTitle => _s('search_empty_title');
  String get searchEmptyMessage => _s('search_empty_message');
  String get searchNoResultsHint => _s('search_no_results_hint');
  String searchTypeSong(Object a) => _f('search_type_song', [a]);
  String searchTypeAlbum(Object a) => _f('search_type_album', [a]);
  String get searchTypeArtist => _s('search_type_artist');
  String searchSongDetail(Object a, Object b) => _f('search_song_detail', [a, b]);
  String cdRemoveRecentSearch(Object a) => _f('cd_remove_recent_search', [a]);
  String get accentCustom => _s('accent_custom');
  String get prefRememberLastTabSummary => _s('pref_remember_last_tab_summary');
  String get prefHideShortSongsSummary => _s('pref_hide_short_songs_summary');
  String get prefShakeToChangeSummary => _s('pref_shake_to_change_summary');
  String get prefSoundFadeSummary => _s('pref_sound_fade_summary');
  String get settingsSectionLibrary => _s('settings_section_library');
  String get settingsSectionPlayback => _s('settings_section_playback');
  String get settingsSectionAbout => _s('settings_section_about');
  String aboutVersion(Object a) => _f('about_version', [a]);
  String get backupImportSummary => _s('backup_import_summary');
  String statsMinutes(Object a) => _f('stats_minutes', [a]);
  String get statsEmptyTitle => _s('stats_empty_title');
  String statsHeroCaption(Object a, Object b) => _f('stats_hero_caption', [a, b]);
  String get statsActivity => _s('stats_activity');
  String get statsActivityNone => _s('stats_activity_none');
  String statsActivitySelected(Object a, Object b) => _f('stats_activity_selected', [a, b]);
  String statsActivityPeak(Object a, Object b) => _f('stats_activity_peak', [a, b]);
  String get crashReportTitle => _s('crash_report_title');
  String get crashReportSummary => _s('crash_report_summary');
  String get crashReportDismiss => _s('crash_report_dismiss');
  String get crashReportSubject => _s('crash_report_subject');
  String get crashReportShare => _s('crash_report_share');
  String songRowSubtitle(Object a, Object b) => _f('song_row_subtitle', [a, b]);
  String get detailPause => _s('detail_pause');
  String get done => _s('done');
  String get favourite => _s('favourite');
  String get cdPlaylistOptions => _s('cd_playlist_options');
  String get playlistEmptyHint => _s('playlist_empty_hint');
  String get queueUpNext => _s('queue_up_next');
  String get navFolders => _s('nav_folders');
  String get folderInternalStorage => _s('folder_internal_storage');
  String folderSdCard(Object a) => _f('folder_sd_card', [a]);
  String get editTags => _s('edit_tags');
  String get prefTransitions => _s('pref_transitions');
  String get prefTransitionsOffSummary => _s('pref_transitions_off_summary');
  String get prefTransitionsFadeSummary => _s('pref_transitions_fade_summary');
  String get prefTransitionsCrossfadeSummary => _s('pref_transitions_crossfade_summary');
  String get transitionOff => _s('transition_off');
  String get transitionFade => _s('transition_fade');
  String get transitionCrossfade => _s('transition_crossfade');
  String get prefTransitionLength => _s('pref_transition_length');
  String transitionSeconds(Object a) => _f('transition_seconds', [a]);
  String get prefGaplessAlbums => _s('pref_gapless_albums');
  String get prefGaplessAlbumsSummary => _s('pref_gapless_albums_summary');
  String get tagEditorTitle => _s('tag_editor_title');
  String get tagEditorSave => _s('tag_editor_save');
  String get tagTitle => _s('tag_title');
  String get tagArtist => _s('tag_artist');
  String get tagAlbum => _s('tag_album');
  String get tagAlbumArtist => _s('tag_album_artist');
  String get tagGenre => _s('tag_genre');
  String get tagYear => _s('tag_year');
  String get tagTrack => _s('tag_track');
  String get tagDisc => _s('tag_disc');
  String get tagLyrics => _s('tag_lyrics');
  String get tagChangePicture => _s('tag_change_picture');
  String get tagRemovePicture => _s('tag_remove_picture');
  String get tagErrorYear => _s('tag_error_year');
  String get tagErrorNumber => _s('tag_error_number');
  String get tagErrorTitle => _s('tag_error_title');
  String get tagEditorUnsupported => _s('tag_editor_unsupported');
  String get tagEditorReadFailed => _s('tag_editor_read_failed');
  String get tagEditorSaved => _s('tag_editor_saved');
  String tagEditorSaveFailed(Object a) => _f('tag_editor_save_failed', [a]);
  String get tagEditorPermissionDenied => _s('tag_editor_permission_denied');
  String get tagEditorDiscardTitle => _s('tag_editor_discard_title');
  String get tagEditorDiscardBody => _s('tag_editor_discard_body');
  String get tagEditorDiscard => _s('tag_editor_discard');
  String get tagEditorKeepEditing => _s('tag_editor_keep_editing');
  String get cdOpenPlayer => _s('cd_open_player');
  String seekPosition(Object a, Object b) => _f('seek_position', [a, b]);
  String get shortcutsTitle => _s('shortcuts_title');
  String get shortcutsSummary => _s('shortcuts_summary');
  String get shortcutPlayPause => _s('shortcut_play_pause');
  String get shortcutNext => _s('shortcut_next');
  String get shortcutPrevious => _s('shortcut_previous');
  String get shortcutSeek => _s('shortcut_seek');
  String get shortcutSearch => _s('shortcut_search');
  String get greetingMorning => _s('greeting_morning');
  String get greetingAfternoon => _s('greeting_afternoon');
  String get greetingEvening => _s('greeting_evening');
  String get unknownArtist => _s('unknown_artist');
  String get cdQueuePanel => _s('cd_queue_panel');
  String get playerWelcomeTitle => _s('player_welcome_title');
  String get playerWelcomeBody => _s('player_welcome_body');
  String get playerWelcomeBrowse => _s('player_welcome_browse');
  String get shuffleAll => _s('shuffle_all');
  String get musicFolders => _s('music_folders');
  String get musicFoldersSummary => _s('music_folders_summary');
  String get musicFolderDefault => _s('music_folder_default');
  String get musicFolderMissing => _s('music_folder_missing');
  String get musicFolderAdd => _s('music_folder_add');
  String musicFolderRemove(Object a) => _f('music_folder_remove', [a]);
  String get musicFolderCovered => _s('music_folder_covered');
  String get musicFolderFailed => _s('music_folder_failed');
  String get libraryRescan => _s('library_rescan');
  String get libraryRescanSummary => _s('library_rescan_summary');
  String libraryScanning(Object a) => _f('library_scanning', [a]);
  String get libraryEmptyBodyDesktop => _s('library_empty_body_desktop');
  String get crashReportSummaryDesktop => _s('crash_report_summary_desktop');
  String get crashReportCopied => _s('crash_report_copied');
  String get soundPresetCustom => _s('sound_preset_custom');
  String get showInFolder => _s('show_in_folder');

  String playedTimes(int count) => _p('played_times', count, [count]);
  String queueCount(int count) => _p('queue_count', count, [count]);
  String songCount(int count) => _p('song_count', count, [count]);
  String searchSectionSongs(int count) => _p('search_section_songs', count, [count]);
  String searchSectionAlbums(int count) => _p('search_section_albums', count, [count]);
  String searchSectionArtists(int count) => _p('search_section_artists', count, [count]);
  String searchSectionPlaylists(int count) => _p('search_section_playlists', count, [count]);
  String statsPlayCount(int count) => _p('stats_play_count', count, [count]);
  String restoreMissing(int count) => _p('restore_missing', count, [count]);
  String restoreLyrics(int count) => _p('restore_lyrics', count, [count]);
  String m3uImported(int count, Object name) => _p('m3u_imported', count, [name, count]);
  String m3uMissing(int count) => _p('m3u_missing', count, [count]);
  String searchSongsCount(int count) => _p('search_songs_count', count, [count]);
  String searchAlbumsCount(int count) => _p('search_albums_count', count, [count]);
  String playlistCount(int count) => _p('playlist_count', count, [count]);
  String folderCount(int count) => _p('folder_count', count, [count]);
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  bool isSupported(Locale locale) => L10n.supportedLanguages.contains(locale.languageCode);

  @override
  Future<L10n> load(Locale locale) async => L10n(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

const _strings = <String, Map<String, String>>{
  'en': {
    'app_name': 'BMusic',
    'initializing': 'Initializing…',
    'fetching_songs': 'Fetching songs, please wait…',
    'unknown': 'Unknown',
    'back': 'Back',
    'cancel': 'Cancel',
    'save': 'Save',
    'play': 'Play',
    'shuffle': 'Shuffle',
    'edit': 'Edit',
    'delete': 'Delete',
    'remove': 'Remove',
    'rename': 'Rename',
    'open': 'Open',
    'add_songs': 'Add Songs',
    'confirm': 'Confirm',
    'dismiss': 'Dismiss',
    'nav_playlists': 'Playlists',
    'nav_songs': 'Songs',
    'nav_albums': 'Albums',
    'nav_artists': 'Artists',
    'settings': 'Settings',
    'appearance': 'Appearance',
    'accent_color': 'Accent Color',
    'general': 'General',
    'language': 'Language',
    'lang_english': 'English',
    'lang_japanese': 'Japanese',
    'lang_spanish': 'Spanish',
    'lang_french': 'French',
    'lang_chinese': 'Chinese',
    'pref_remember_last_tab': 'Remember last open tab',
    'pref_hide_short_songs': 'Hide short songs (< 1 min)',
    'pref_shake_to_change': 'Shake to change song',
    'pref_sound_fade': 'Sound fades as songs ends',
    'now_playing': 'Now Playing',
    'queue': 'Queue',
    'equalizer': 'Equalizer',
    'playlist_favourites': 'Favourites',
    'playlist_recently_added': 'Recently Added',
    'playlist_most_played': 'Most Played',
    'playlist_recently_played': 'Recently Played',
    'custom_playlists': 'Custom Playlists',
    'search_songs': 'Search songs',
    'songs_count': 'Songs(%d)',
    'playlist_details': '%1\$d songs - %2\$s',
    'create_playlist': 'Create Playlist',
    'add_custom_playlist': 'Add Custom Playlist',
    'playlist_name': 'Playlist name',
    'specify_playlist_name': 'Specify Playlist name',
    'btn_create': 'Create',
    'song_s_count': '%d Song(s)',
    'artist_album_details': '%1\$d album(s) - %2\$d song(s)',
    'play_all': 'Play All',
    'filter_song_list': 'Filter song list',
    'selected_count': 'Selected: %d',
    'artist_label': 'Artist: %s',
    'album_label': 'Album: %s',
    'song_detail_label': '%1\$s • %2\$s',
    'error_unexpected': 'Unexpected error encountered, try again',
    'error_album_not_found': 'Album not found with id: %d',
    'error_artist_not_found': 'Artist not found with id: %d',
    'error_storage_permission': 'Storage permission required to load song list',
    'delete_confirmation_title': 'Delete Confirmation',
    'delete_playlist_message': 'Are you sure you want to delete the %s playlist?',
    'library_root': 'Library',
    'songs_browsable': 'Songs',
    'albums_browsable': 'Albums',
    'artists_browsable': 'Artists',
    'permission_title': 'Allow access to your music',
    'permission_body': 'BMusic needs permission to read the audio files on this device so it can show and play your music.',
    'permission_grant': 'Allow access',
    'open_settings': 'Open settings',
    'retry': 'Try again',
    'error_title': 'Something went wrong',
    'library_empty_title': 'No music found',
    'library_empty_body':
        'Copy audio files to this device and they will appear here automatically.',
    'error_cannot_play': 'Couldn\'t play “%1\$s”. Skipping it.',
    'error_cannot_play_generic': 'This track can\'t be played.',
    'player_unavailable': 'Can\'t connect to the music player. Try again.',
    'cd_play': 'Play',
    'cd_pause': 'Pause',
    'cd_next': 'Next track',
    'cd_previous': 'Previous track',
    'cd_forward': 'Forward 10 seconds',
    'cd_rewind': 'Back 10 seconds',
    'accent_dynamic': 'Match wallpaper',
    'add_to_favourites': 'Add to favourites',
    'remove_from_favourites': 'Remove from favourites',
    'add_to_playlist': 'Add to playlist',
    'add_to_queue': 'Add to queue',
    'added_to_playlist': 'Added to %1\$s',
    'added_to_queue': '“%1\$s” added to the queue',
    'playing_next': '“%1\$s” plays next',
    'play_next': 'Play next',
    'go_to_album': 'Go to album',
    'go_to_artist': 'Go to artist',
    'share': 'Share',
    'remove_from_playlist': 'Remove from playlist',
    'new_playlist': 'New playlist',
    'rename_playlist': 'Rename playlist',
    'no_custom_playlists': 'No playlists yet. Tap + to create one.',
    'select_all': 'Select all',
    'save_as_playlist': 'Save as playlist',
    'saved_as_playlist': 'Saved as %1\$s',
    'clear_queue': 'Clear queue',
    'clear_queue_message': 'Remove every song from the queue? Playback stops.',
    'search': 'Search',
    'search_library_hint': 'Search songs, albums, artists and playlists',
    'search_no_results': 'No results for “%1\$s”',
    'clear_search': 'Clear search',
    'sort_by': 'Sort: %1\$s',
    'sort_title': 'Title',
    'sort_artist': 'Artist',
    'sort_album': 'Album',
    'sort_date_added': 'Recently added',
    'sort_duration': 'Longest first',
    'playing_tab': 'Playing',
    'language_system_default': 'System default',
    'cd_now_playing': 'Now playing',
    'cd_song_options': 'Song options',
    'cd_remove_from_queue': 'Remove from queue',
    'cd_reorder': 'Drag to reorder',
    'cd_repeat_off': 'Repeat off',
    'cd_repeat_all': 'Repeat all',
    'cd_repeat_one': 'Repeat one',
    'cd_shuffle_on': 'Shuffle on',
    'cd_shuffle_off': 'Shuffle off',
    'playback_speed': 'Playback speed',
    'sleep_timer': 'Sleep timer',
    'sleep_timer_on': 'Sleep timer on',
    'sleep_timer_stops_in': 'Music stops in %1\$s',
    'sleep_timer_add_10': '+10 min',
    'sleep_timer_off': 'Turn off',
    'sleep_timer_after_song_active': 'Music stops when this song ends',
    'sleep_timer_minutes': '%1\$d min',
    'sleep_timer_end_of_song': 'End of song',
    'sound_effects': 'Sound effects',
    'effects_unsupported': 'This device does not support extra sound effects.',
    'bass_boost': 'Bass boost',
    'virtualizer': 'Surround',
    'loudness_boost': 'Loudness boost',
    'percent_value': '%1\$d%%',
    'stats_title': 'Listening stats',
    'stats_period_week': '7 days',
    'stats_period_month': '30 days',
    'stats_period_all': 'All time',
    'stats_plays': 'Plays',
    'stats_time': 'Listening time',
    'stats_songs': 'Songs',
    'stats_top_songs': 'Top songs',
    'stats_top_artists': 'Top artists',
    'stats_empty': 'Play some music and your stats will appear here. A song counts after 30 seconds of listening.',
    'stats_hours_minutes': '%1\$dh %2\$dm',
    'backup_title': 'Backup',
    'backup_description': 'Save your favourites, playlists, play counts and listening history to a file, then restore them on this or another device.',
    'backup_export': 'Back up',
    'backup_import': 'Restore',
    'backup_done': 'Backup saved: %1\$d favourites and %2\$d playlists.',
    'backup_invalid_file': 'This file is not a BMusic backup.',
    'backup_failed': 'Something went wrong with the file. Nothing was changed.',
    'restore_done': 'Restored %1\$d favourites, %2\$d new playlists and %3\$d playlist songs.',
    'lyrics': 'Lyrics',
    'lyrics_nothing_playing': 'Nothing is playing',
    'lyrics_none': 'No lyrics for this song',
    'lyrics_none_hint': 'Lyrics stored in the song file show here automatically. You can also import a .lrc file for this song.',
    'lyrics_import': 'Import .lrc file',
    'lyrics_replace': 'Replace lyrics',
    'lyrics_remove_imported': 'Remove imported lyrics',
    'lyrics_import_failed': 'That file has no lyrics BMusic can read.',
    'playlist_rediscover': 'Rediscover',
    'playlist_never_played': 'Never played',
    'widget_name': 'Now playing',
    'widget_description': 'The song that is playing, with play, previous and next buttons.',
    'widget_idle': 'Tap to open BMusic',
    'pref_replay_gain': 'Volume levelling (ReplayGain)',
    'pref_replay_gain_summary':
        'Plays songs at an even loudness using ReplayGain tags. Songs without tags play unchanged.',
    'replay_gain_off': 'Off',
    'replay_gain_track': 'Per song',
    'replay_gain_album': 'Per album',
    'playlists_browsable': 'Playlists',
    'export_m3u': 'Export as M3U',
    'import_m3u': 'Import M3U',
    'm3u_exported': 'Playlist exported.',
    'm3u_invalid_file': 'That file is not an M3U playlist.',
    'm3u_no_songs_found': 'None of the songs in that playlist are on this device.',
    'm3u_failed': 'Something went wrong with the file. Nothing was changed.',
    'effects_knob_hint': 'Turn a knob to adjust. Double-tap to reset.',
    'search_filter_all': 'All',
    'search_filter_songs': 'Songs',
    'search_filter_albums': 'Albums',
    'search_filter_artists': 'Artists',
    'search_filter_playlists': 'Playlists',
    'search_filter_count': '%1\$s · %2\$d',
    'search_top_result': 'Top result',
    'search_see_all': 'See all',
    'search_recent': 'Recent searches',
    'search_clear_history': 'Clear',
    'search_empty_title': 'Search your library',
    'search_empty_message': 'Find songs, albums, artists and playlists as you type.',
    'search_no_results_hint': 'Check the spelling or try fewer words.',
    'search_type_song': 'Song · %1\$s',
    'search_type_album': 'Album · %1\$s',
    'search_type_artist': 'Artist',
    'search_song_detail': '%1\$s · %2\$s',
    'cd_remove_recent_search': 'Remove “%1\$s” from recent searches',
    'accent_custom': 'Your chosen colour',
    'pref_remember_last_tab_summary': 'Open on the tab you used last',
    'pref_hide_short_songs_summary': 'Keeps ringtones and voice notes out of your library',
    'pref_shake_to_change_summary': 'Shake your phone to skip to the next song',
    'pref_sound_fade_summary': 'Fades out the last seconds of each song',
    'settings_section_library': 'Library',
    'settings_section_playback': 'Playback',
    'settings_section_about': 'About',
    'about_version': 'Version %1\$s',
    'backup_import_summary': 'Merge a backup file into this device. Nothing here is deleted.',
    'stats_minutes': '%1\$d min',
    'stats_empty_title': 'No listening yet',
    'stats_hero_caption': '%1\$s · %2\$s a day on average',
    'stats_activity': 'Activity',
    'stats_activity_none': 'No plays in this period',
    'stats_activity_selected': '%1\$s · %2\$s',
    'stats_activity_peak': 'Busiest: %1\$s · %2\$s',
    'crash_report_title': 'Send crash report',
    'crash_report_summary': 'BMusic closed unexpectedly. Share the details so it can be fixed.',
    'crash_report_dismiss': 'Delete crash report',
    'crash_report_subject': 'BMusic crash report',
    'crash_report_share': 'Share crash report',
    'song_row_subtitle': '%1\$s · %2\$s',
    'detail_pause': 'Pause',
    'done': 'Done',
    'favourite': 'Favourite',
    'cd_playlist_options': 'Playlist options',
    'playlist_empty_hint': 'No songs here yet.',
    'queue_up_next': 'Up next',
    'nav_folders': 'Folders',
    'folder_internal_storage': 'Internal storage',
    'folder_sd_card': 'SD card (%1\$s)',
    'edit_tags': 'Edit tags',
    'pref_transitions': 'Song transitions',
    'pref_transitions_off_summary': 'Each song starts right after the last',
    'pref_transitions_fade_summary': 'The ending song fades out, then the next fades in',
    'pref_transitions_crossfade_summary': 'The next song starts as the ending one fades out',
    'transition_off': 'Off',
    'transition_fade': 'Fade',
    'transition_crossfade': 'Crossfade',
    'pref_transition_length': 'Length',
    'transition_seconds': '%d s',
    'pref_gapless_albums': 'Keep albums gapless',
    'pref_gapless_albums_summary': 'No crossfade between an album\'s tracks played in order',
    'tag_editor_title': 'Edit tags',
    'tag_editor_save': 'Save',
    'tag_title': 'Title',
    'tag_artist': 'Artist',
    'tag_album': 'Album',
    'tag_album_artist': 'Album artist',
    'tag_genre': 'Genre',
    'tag_year': 'Year',
    'tag_track': 'Track',
    'tag_disc': 'Disc',
    'tag_lyrics': 'Lyrics',
    'tag_change_picture': 'Change picture',
    'tag_remove_picture': 'Remove picture',
    'tag_error_year': 'Use a year like 1999',
    'tag_error_number': 'Use a number like 3',
    'tag_error_title': 'A title is needed',
    'tag_editor_unsupported': 'This type of file can\'t be edited.',
    'tag_editor_read_failed': 'Couldn\'t read this song\'s tags.',
    'tag_editor_saved': 'Tags saved',
    'tag_editor_save_failed': 'Couldn\'t save the tags: %1\$s',
    'tag_editor_permission_denied': 'BMusic wasn\'t allowed to change this file.',
    'tag_editor_discard_title': 'Discard changes?',
    'tag_editor_discard_body': 'Your edits to this song will be lost.',
    'tag_editor_discard': 'Discard',
    'tag_editor_keep_editing': 'Keep editing',
    'cd_open_player': 'open the player',
    'seek_position': '%1\$s of %2\$s',
    'shortcuts_title': 'Keyboard shortcuts',
    'shortcuts_summary': 'For tablets and Chromebooks with a keyboard',
    'shortcut_play_pause': 'Play or pause',
    'shortcut_next': 'Next song',
    'shortcut_previous': 'Previous song',
    'shortcut_seek': 'Forward / back 10 seconds',
    'shortcut_search': 'Search',
    'greeting_morning': 'Good morning',
    'greeting_afternoon': 'Good afternoon',
    'greeting_evening': 'Good evening',
    'unknown_artist': 'Unknown artist',
    'cd_queue_panel': 'Queue, lyrics and equalizer',
    'player_welcome_title': 'Pick something to play',
    'player_welcome_body':
        'Choose a song from your library, or let BMusic shuffle everything for you.',
    'player_welcome_browse': 'Browse songs',
    'shuffle_all': 'Shuffle all',
    'music_folders': 'Music folders',
    'music_folders_summary': 'BMusic looks for songs in these folders and everything inside them',
    'music_folder_default': 'Your Music folder',
    'music_folder_missing': 'Not available right now',
    'music_folder_add': 'Add folder',
    'music_folder_remove': 'Remove %1\$s',
    'music_folder_covered': 'That folder is already included',
    'music_folder_failed': 'BMusic can\'t open that folder',
    'library_rescan': 'Scan for new music',
    'library_rescan_summary': 'New, changed and deleted files are picked up',
    'library_scanning': 'Scanning… %1\$d files',
    'library_empty_body_desktop':
        'Put audio files in your Music folder, or add another folder in Settings.',
    'crash_report_summary_desktop':
        'BMusic ran into a problem. Copy the details so it can be fixed.',
    'crash_report_copied': 'Crash report copied',
    'sound_preset_custom': 'Custom',
    'show_in_folder': 'Show in folder',
  },
  'es': {
    'app_name': 'BMusic',
    'initializing': 'Inicializando…',
    'fetching_songs': 'Buscando canciones, por favor espere…',
    'unknown': 'Desconocido',
    'back': 'Atrás',
    'cancel': 'Cancelar',
    'save': 'Guardar',
    'play': 'Reproducir',
    'shuffle': 'Aleatorio',
    'edit': 'Editar',
    'delete': 'Eliminar',
    'remove': 'Quitar',
    'rename': 'Renombrar',
    'open': 'Abrir',
    'add_songs': 'Agregar canciones',
    'confirm': 'Confirmar',
    'dismiss': 'Descartar',
    'nav_playlists': 'Listas',
    'nav_songs': 'Canciones',
    'nav_albums': 'Álbumes',
    'nav_artists': 'Artistas',
    'settings': 'Ajustes',
    'appearance': 'Apariencia',
    'accent_color': 'Color de acento',
    'general': 'General',
    'language': 'Idioma',
    'lang_english': 'Inglés',
    'lang_japanese': 'Japonés',
    'lang_spanish': 'Español',
    'lang_french': 'Francés',
    'lang_chinese': 'Chino',
    'pref_remember_last_tab': 'Recordar última pestaña',
    'pref_hide_short_songs': 'Ocultar canciones cortas (< 1 min)',
    'pref_shake_to_change': 'Agitar para cambiar canción',
    'pref_sound_fade': 'Desvanecimiento al final',
    'now_playing': 'Reproduciendo',
    'queue': 'Cola',
    'equalizer': 'Ecualizador',
    'playlist_favourites': 'Favoritos',
    'playlist_recently_added': 'Añadido recientemente',
    'playlist_most_played': 'Más escuchadas',
    'playlist_recently_played': 'Escuchadas recientemente',
    'custom_playlists': 'Listas personalizadas',
    'search_songs': 'Buscar canciones',
    'songs_count': 'Canciones(%d)',
    'playlist_details': '%1\$d canciones - %2\$s',
    'create_playlist': 'Crear lista',
    'add_custom_playlist': 'Agregar lista personalizada',
    'playlist_name': 'Nombre de la lista',
    'specify_playlist_name': 'Especificar nombre de la lista',
    'btn_create': 'Crear',
    'song_s_count': '%d Canción(es)',
    'artist_album_details': '%1\$d álbum(es) - %2\$d canción(es)',
    'play_all': 'Reproducir todo',
    'filter_song_list': 'Filtrar lista',
    'selected_count': 'Seleccionado: %d',
    'artist_label': 'Artista: %s',
    'album_label': 'Álbum: %s',
    'song_detail_label': '%1\$s • %2\$s',
    'error_unexpected': 'Error inesperado, intente de nuevo',
    'error_album_not_found': 'Álbum no encontrado con id: %d',
    'error_artist_not_found': 'Artista no encontrado con id: %d',
    'error_storage_permission': 'Permiso de almacenamiento requerido',
    'delete_confirmation_title': 'Confirmación de eliminación',
    'delete_playlist_message': '¿Está seguro de que desea eliminar la lista %s?',
    'library_root': 'Biblioteca',
    'songs_browsable': 'Canciones',
    'albums_browsable': 'Álbumes',
    'artists_browsable': 'Artistas',
    'permission_title': 'Permite el acceso a tu música',
    'permission_body': 'BMusic necesita permiso para leer los archivos de audio de este dispositivo y así mostrar y reproducir tu música.',
    'permission_grant': 'Permitir acceso',
    'open_settings': 'Abrir ajustes',
    'retry': 'Reintentar',
    'error_title': 'Algo salió mal',
    'library_empty_title': 'No se encontró música',
    'library_empty_body':
        'Copia archivos de audio a este dispositivo y aparecerán aquí automáticamente.',
    'error_cannot_play': 'No se pudo reproducir «%1\$s». Se omitirá.',
    'error_cannot_play_generic': 'Esta pista no se puede reproducir.',
    'player_unavailable': 'No se puede conectar con el reproductor. Inténtalo de nuevo.',
    'cd_play': 'Reproducir',
    'cd_pause': 'Pausar',
    'cd_next': 'Pista siguiente',
    'cd_previous': 'Pista anterior',
    'cd_forward': 'Adelantar 10 segundos',
    'cd_rewind': 'Retroceder 10 segundos',
    'accent_dynamic': 'Según el fondo de pantalla',
    'add_to_favourites': 'Añadir a favoritos',
    'remove_from_favourites': 'Quitar de favoritos',
    'add_to_playlist': 'Añadir a una lista',
    'add_to_queue': 'Añadir a la cola',
    'added_to_playlist': 'Añadida a %1\$s',
    'added_to_queue': '«%1\$s» añadida a la cola',
    'playing_next': '«%1\$s» sonará a continuación',
    'play_next': 'Reproducir a continuación',
    'go_to_album': 'Ir al álbum',
    'go_to_artist': 'Ir al artista',
    'share': 'Compartir',
    'remove_from_playlist': 'Quitar de la lista',
    'new_playlist': 'Nueva lista',
    'rename_playlist': 'Cambiar nombre de la lista',
    'no_custom_playlists': 'Aún no hay listas. Toca + para crear una.',
    'select_all': 'Seleccionar todo',
    'save_as_playlist': 'Guardar como lista',
    'saved_as_playlist': 'Guardada como %1\$s',
    'clear_queue': 'Vaciar cola',
    'clear_queue_message': '¿Quitar todas las canciones de la cola? La reproducción se detendrá.',
    'search': 'Buscar',
    'search_library_hint': 'Busca canciones, álbumes, artistas y listas',
    'search_no_results': 'Sin resultados para «%1\$s»',
    'clear_search': 'Borrar búsqueda',
    'sort_by': 'Orden: %1\$s',
    'sort_title': 'Título',
    'sort_artist': 'Artista',
    'sort_album': 'Álbum',
    'sort_date_added': 'Añadidas recientemente',
    'sort_duration': 'Más largas primero',
    'playing_tab': 'Reproduciendo',
    'language_system_default': 'Predeterminado del sistema',
    'cd_now_playing': 'Reproduciendo ahora',
    'cd_song_options': 'Opciones de la canción',
    'cd_remove_from_queue': 'Quitar de la cola',
    'cd_reorder': 'Arrastra para reordenar',
    'cd_repeat_off': 'Repetición desactivada',
    'cd_repeat_all': 'Repetir todo',
    'cd_repeat_one': 'Repetir una',
    'cd_shuffle_on': 'Aleatorio activado',
    'cd_shuffle_off': 'Aleatorio desactivado',
    'playback_speed': 'Velocidad de reproducción',
    'sleep_timer': 'Temporizador',
    'sleep_timer_on': 'Temporizador activado',
    'sleep_timer_stops_in': 'La música se detiene en %1\$s',
    'sleep_timer_add_10': '+10 min',
    'sleep_timer_off': 'Desactivar',
    'sleep_timer_after_song_active': 'La música se detiene al acabar esta canción',
    'sleep_timer_minutes': '%1\$d min',
    'sleep_timer_end_of_song': 'Al final de la canción',
    'sound_effects': 'Efectos de sonido',
    'effects_unsupported': 'Este dispositivo no admite efectos de sonido adicionales.',
    'bass_boost': 'Refuerzo de graves',
    'virtualizer': 'Envolvente',
    'loudness_boost': 'Aumento de volumen',
    'percent_value': '%1\$d %%',
    'stats_title': 'Estadísticas de escucha',
    'stats_period_week': '7 días',
    'stats_period_month': '30 días',
    'stats_period_all': 'Siempre',
    'stats_plays': 'Reproducciones',
    'stats_time': 'Tiempo de escucha',
    'stats_songs': 'Canciones',
    'stats_top_songs': 'Canciones más escuchadas',
    'stats_top_artists': 'Artistas más escuchados',
    'stats_empty': 'Escucha música y tus estadísticas aparecerán aquí. Una canción cuenta tras 30 segundos de escucha.',
    'stats_hours_minutes': '%1\$d h %2\$d min',
    'backup_title': 'Copia de seguridad',
    'backup_description': 'Guarda tus favoritos, listas, reproducciones e historial en un archivo y restáuralos en este u otro dispositivo.',
    'backup_export': 'Crear copia',
    'backup_import': 'Restaurar',
    'backup_done': 'Copia guardada: %1\$d favoritos y %2\$d listas.',
    'backup_invalid_file': 'Este archivo no es una copia de BMusic.',
    'backup_failed': 'Hubo un problema con el archivo. No se cambió nada.',
    'restore_done':
        'Se restauraron %1\$d favoritos, %2\$d listas nuevas y %3\$d canciones de listas.',
    'lyrics': 'Letra',
    'lyrics_nothing_playing': 'No se está reproduciendo nada',
    'lyrics_none': 'Esta canción no tiene letra',
    'lyrics_none_hint': 'La letra guardada en el archivo aparece aquí automáticamente. También puedes importar un archivo .lrc para esta canción.',
    'lyrics_import': 'Importar archivo .lrc',
    'lyrics_replace': 'Cambiar letra',
    'lyrics_remove_imported': 'Quitar letra importada',
    'lyrics_import_failed': 'Ese archivo no tiene una letra que BMusic pueda leer.',
    'playlist_rediscover': 'Redescubre',
    'playlist_never_played': 'Nunca escuchadas',
    'widget_name': 'Reproduciendo',
    'widget_description':
        'La canción en reproducción, con botones de reproducir, anterior y siguiente.',
    'widget_idle': 'Toca para abrir BMusic',
    'pref_replay_gain': 'Nivelar volumen (ReplayGain)',
    'pref_replay_gain_summary': 'Reproduce las canciones con un volumen uniforme usando las etiquetas ReplayGain. Las canciones sin etiquetas suenan igual.',
    'replay_gain_off': 'Desactivado',
    'replay_gain_track': 'Por canción',
    'replay_gain_album': 'Por álbum',
    'playlists_browsable': 'Listas',
    'export_m3u': 'Exportar como M3U',
    'import_m3u': 'Importar M3U',
    'm3u_exported': 'Lista exportada.',
    'm3u_invalid_file': 'Ese archivo no es una lista M3U.',
    'm3u_no_songs_found': 'Ninguna canción de esa lista está en este dispositivo.',
    'm3u_failed': 'Hubo un problema con el archivo. No se cambió nada.',
    'effects_knob_hint': 'Gira una rueda para ajustar. Toca dos veces para restablecer.',
    'search_filter_all': 'Todo',
    'search_filter_songs': 'Canciones',
    'search_filter_albums': 'Álbumes',
    'search_filter_artists': 'Artistas',
    'search_filter_playlists': 'Listas',
    'search_filter_count': '%1\$s · %2\$d',
    'search_top_result': 'Mejor resultado',
    'search_see_all': 'Ver todo',
    'search_recent': 'Búsquedas recientes',
    'search_clear_history': 'Borrar',
    'search_empty_title': 'Busca en tu biblioteca',
    'search_empty_message': 'Encuentra canciones, álbumes, artistas y listas mientras escribes.',
    'search_no_results_hint': 'Revisa la ortografía o prueba con menos palabras.',
    'search_type_song': 'Canción · %1\$s',
    'search_type_album': 'Álbum · %1\$s',
    'search_type_artist': 'Artista',
    'search_song_detail': '%1\$s · %2\$s',
    'cd_remove_recent_search': 'Quitar «%1\$s» de las búsquedas recientes',
    'accent_custom': 'El color que elegiste',
    'pref_remember_last_tab_summary': 'Abrir en la última pestaña usada',
    'pref_hide_short_songs_summary': 'Deja fuera los tonos y notas de voz',
    'pref_shake_to_change_summary': 'Agita el teléfono para pasar a la siguiente canción',
    'pref_sound_fade_summary': 'Atenúa los últimos segundos de cada canción',
    'settings_section_library': 'Biblioteca',
    'settings_section_playback': 'Reproducción',
    'settings_section_about': 'Acerca de',
    'about_version': 'Versión %1\$s',
    'backup_import_summary':
        'Combina una copia con los datos de este dispositivo. No se borra nada.',
    'stats_minutes': '%1\$d min',
    'stats_empty_title': 'Aún no hay escuchas',
    'stats_hero_caption': '%1\$s · %2\$s al día de media',
    'stats_activity': 'Actividad',
    'stats_activity_none': 'Sin reproducciones en este periodo',
    'stats_activity_selected': '%1\$s · %2\$s',
    'stats_activity_peak': 'Más activo: %1\$s · %2\$s',
    'crash_report_title': 'Enviar informe de error',
    'crash_report_summary':
        'BMusic se cerró de forma inesperada. Comparte los detalles para que se pueda corregir.',
    'crash_report_dismiss': 'Eliminar informe de error',
    'crash_report_subject': 'Informe de error de BMusic',
    'crash_report_share': 'Compartir informe de error',
    'song_row_subtitle': '%1\$s · %2\$s',
    'detail_pause': 'Pausar',
    'done': 'Listo',
    'favourite': 'Favorita',
    'cd_playlist_options': 'Opciones de la lista',
    'playlist_empty_hint': 'Aún no hay canciones.',
    'queue_up_next': 'A continuación',
    'nav_folders': 'Carpetas',
    'folder_internal_storage': 'Almacenamiento interno',
    'folder_sd_card': 'Tarjeta SD (%1\$s)',
    'edit_tags': 'Editar etiquetas',
    'pref_transitions': 'Transiciones entre canciones',
    'pref_transitions_off_summary': 'Cada canción empieza justo después de la anterior',
    'pref_transitions_fade_summary':
        'La canción que termina se desvanece y la siguiente aparece gradualmente',
    'pref_transitions_crossfade_summary':
        'La siguiente canción empieza mientras la anterior se desvanece',
    'transition_off': 'No',
    'transition_fade': 'Fundido',
    'transition_crossfade': 'Encadenado',
    'pref_transition_length': 'Duración',
    'transition_seconds': '%d s',
    'pref_gapless_albums': 'Álbumes sin pausas',
    'pref_gapless_albums_summary': 'Sin encadenado entre pistas de un álbum en orden',
    'tag_editor_title': 'Editar etiquetas',
    'tag_editor_save': 'Guardar',
    'tag_title': 'Título',
    'tag_artist': 'Artista',
    'tag_album': 'Álbum',
    'tag_album_artist': 'Artista del álbum',
    'tag_genre': 'Género',
    'tag_year': 'Año',
    'tag_track': 'Pista',
    'tag_disc': 'Disco',
    'tag_lyrics': 'Letra',
    'tag_change_picture': 'Cambiar imagen',
    'tag_remove_picture': 'Quitar imagen',
    'tag_error_year': 'Usa un año como 1999',
    'tag_error_number': 'Usa un número como 3',
    'tag_error_title': 'Falta el título',
    'tag_editor_unsupported': 'Este tipo de archivo no se puede editar.',
    'tag_editor_read_failed': 'No se pudieron leer las etiquetas.',
    'tag_editor_saved': 'Etiquetas guardadas',
    'tag_editor_save_failed': 'No se pudieron guardar: %1\$s',
    'tag_editor_permission_denied': 'BMusic no tiene permiso para cambiar este archivo.',
    'tag_editor_discard_title': '¿Descartar cambios?',
    'tag_editor_discard_body': 'Se perderán los cambios en esta canción.',
    'tag_editor_discard': 'Descartar',
    'tag_editor_keep_editing': 'Seguir editando',
    'cd_open_player': 'abrir el reproductor',
    'seek_position': '%1\$s de %2\$s',
    'shortcuts_title': 'Atajos de teclado',
    'shortcuts_summary': 'Para tabletas y Chromebooks con teclado',
    'shortcut_play_pause': 'Reproducir o pausar',
    'shortcut_next': 'Siguiente canción',
    'shortcut_previous': 'Canción anterior',
    'shortcut_seek': 'Avanzar / retroceder 10 segundos',
    'shortcut_search': 'Buscar',
    'greeting_morning': 'Buenos días',
    'greeting_afternoon': 'Buenas tardes',
    'greeting_evening': 'Buenas noches',
    'unknown_artist': 'Artista desconocido',
    'cd_queue_panel': 'Cola, letras y ecualizador',
    'player_welcome_title': 'Elige algo para escuchar',
    'player_welcome_body': 'Elige una canción de tu biblioteca o deja que BMusic lo mezcle todo.',
    'player_welcome_browse': 'Ver canciones',
    'shuffle_all': 'Aleatorio',
    'music_folders': 'Carpetas de música',
    'music_folders_summary': 'BMusic busca canciones en estas carpetas y en todo su contenido',
    'music_folder_default': 'Tu carpeta Música',
    'music_folder_missing': 'No disponible en este momento',
    'music_folder_add': 'Añadir carpeta',
    'music_folder_remove': 'Quitar %1\$s',
    'music_folder_covered': 'Esa carpeta ya está incluida',
    'music_folder_failed': 'BMusic no puede abrir esa carpeta',
    'library_rescan': 'Buscar música nueva',
    'library_rescan_summary': 'Detecta archivos nuevos, modificados y eliminados',
    'library_scanning': 'Buscando… %1\$d archivos',
    'library_empty_body_desktop':
        'Pon archivos de audio en tu carpeta Música o añade otra carpeta en Ajustes.',
    'crash_report_summary_desktop':
        'BMusic ha tenido un problema. Copia los detalles para que se pueda corregir.',
    'crash_report_copied': 'Informe de error copiado',
    'sound_preset_custom': 'Personalizado',
    'show_in_folder': 'Mostrar en la carpeta',
  },
  'fr': {
    'app_name': 'BMusic',
    'initializing': 'Initialisation…',
    'fetching_songs': 'Recherche de chansons, veuillez patienter…',
    'unknown': 'Inconnu',
    'back': 'Retour',
    'cancel': 'Annuler',
    'save': 'Enregistrer',
    'play': 'Lire',
    'shuffle': 'Aléatoire',
    'edit': 'Modifier',
    'delete': 'Supprimer',
    'remove': 'Retirer',
    'rename': 'Renommer',
    'open': 'Ouvrir',
    'add_songs': 'Ajouter des chansons',
    'confirm': 'Confirmer',
    'dismiss': 'Ignorer',
    'nav_playlists': 'Playlists',
    'nav_songs': 'Chansons',
    'nav_albums': 'Albums',
    'nav_artists': 'Artistes',
    'settings': 'Paramètres',
    'appearance': 'Apparence',
    'accent_color': 'Couleur d\'accentuation',
    'general': 'Général',
    'language': 'Langue',
    'lang_english': 'Anglais',
    'lang_japanese': 'Japonais',
    'lang_spanish': 'Espagnol',
    'lang_french': 'Français',
    'lang_chinese': 'Chinois',
    'pref_remember_last_tab': 'Mémoriser le dernier onglet',
    'pref_hide_short_songs': 'Masquer chansons courtes (< 1 min)',
    'pref_shake_to_change': 'Secouer pour changer de chanson',
    'pref_sound_fade': 'Fondu sonore à la fin',
    'now_playing': 'Lecture en cours',
    'queue': 'File d\'attente',
    'equalizer': 'Égaliseur',
    'playlist_favourites': 'Favoris',
    'playlist_recently_added': 'Ajoutés récemment',
    'playlist_most_played': 'Les plus écoutées',
    'playlist_recently_played': 'Écoutées récemment',
    'custom_playlists': 'Playlists personnalisées',
    'search_songs': 'Rechercher des chansons',
    'songs_count': 'Chansons(%d)',
    'playlist_details': '%1\$d chansons - %2\$s',
    'create_playlist': 'Créer une playlist',
    'add_custom_playlist': 'Ajouter une playlist personnalisée',
    'playlist_name': 'Nom de la playlist',
    'specify_playlist_name': 'Spécifier le nom de la playlist',
    'btn_create': 'Créer',
    'song_s_count': '%d Chanson(s)',
    'artist_album_details': '%1\$d album(s) - %2\$d chanson(s)',
    'play_all': 'Tout lire',
    'filter_song_list': 'Filtrer la liste',
    'selected_count': 'Sélectionné: %d',
    'artist_label': 'Artiste: %s',
    'album_label': 'Album: %s',
    'song_detail_label': '%1\$s • %2\$s',
    'error_unexpected': 'Erreur inattendue, réessayez',
    'error_album_not_found': 'Album introuvable avec l\'id: %d',
    'error_artist_not_found': 'Artiste introuvable avec l\'id: %d',
    'error_storage_permission': 'Autorisation de stockage requise',
    'delete_confirmation_title': 'Confirmation de suppression',
    'delete_playlist_message': 'Voulez-vous vraiment supprimer la playlist %s ?',
    'library_root': 'Bibliothèque',
    'songs_browsable': 'Chansons',
    'albums_browsable': 'Albums',
    'artists_browsable': 'Artistes',
    'permission_title': 'Autorisez l\'accès à votre musique',
    'permission_body': 'BMusic a besoin d\'autorisation pour lire les fichiers audio de cet appareil afin d\'afficher et de lire votre musique.',
    'permission_grant': 'Autoriser l\'accès',
    'open_settings': 'Ouvrir les paramètres',
    'retry': 'Réessayer',
    'error_title': 'Un problème est survenu',
    'library_empty_title': 'Aucune musique trouvée',
    'library_empty_body':
        'Copiez des fichiers audio sur cet appareil et ils apparaîtront ici automatiquement.',
    'error_cannot_play': 'Impossible de lire « %1\$s ». Morceau ignoré.',
    'error_cannot_play_generic': 'Ce morceau ne peut pas être lu.',
    'player_unavailable': 'Impossible de se connecter au lecteur. Réessayez.',
    'cd_play': 'Lecture',
    'cd_pause': 'Pause',
    'cd_next': 'Morceau suivant',
    'cd_previous': 'Morceau précédent',
    'cd_forward': 'Avancer de 10 secondes',
    'cd_rewind': 'Reculer de 10 secondes',
    'accent_dynamic': 'Selon le fond d\'écran',
    'add_to_favourites': 'Ajouter aux favoris',
    'remove_from_favourites': 'Retirer des favoris',
    'add_to_playlist': 'Ajouter à une playlist',
    'add_to_queue': 'Ajouter à la file',
    'added_to_playlist': 'Ajouté à %1\$s',
    'added_to_queue': '« %1\$s » ajouté à la file',
    'playing_next': '« %1\$s » sera lu ensuite',
    'play_next': 'Lire ensuite',
    'go_to_album': 'Aller à l\'album',
    'go_to_artist': 'Aller à l\'artiste',
    'share': 'Partager',
    'remove_from_playlist': 'Retirer de la playlist',
    'new_playlist': 'Nouvelle playlist',
    'rename_playlist': 'Renommer la playlist',
    'no_custom_playlists': 'Aucune playlist pour l\'instant. Touchez + pour en créer une.',
    'select_all': 'Tout sélectionner',
    'save_as_playlist': 'Enregistrer en playlist',
    'saved_as_playlist': 'Enregistrée sous %1\$s',
    'clear_queue': 'Vider la file',
    'clear_queue_message': 'Retirer tous les morceaux de la file ? La lecture s\'arrêtera.',
    'search': 'Rechercher',
    'search_library_hint': 'Rechercher des morceaux, albums, artistes et playlists',
    'search_no_results': 'Aucun résultat pour « %1\$s »',
    'clear_search': 'Effacer la recherche',
    'sort_by': 'Tri : %1\$s',
    'sort_title': 'Titre',
    'sort_artist': 'Artiste',
    'sort_album': 'Album',
    'sort_date_added': 'Ajout récent',
    'sort_duration': 'Plus longs d\'abord',
    'playing_tab': 'Lecture',
    'language_system_default': 'Langue du système',
    'cd_now_playing': 'En cours de lecture',
    'cd_song_options': 'Options du morceau',
    'cd_remove_from_queue': 'Retirer de la file',
    'cd_reorder': 'Glisser pour réorganiser',
    'cd_repeat_off': 'Répétition désactivée',
    'cd_repeat_all': 'Tout répéter',
    'cd_repeat_one': 'Répéter un titre',
    'cd_shuffle_on': 'Lecture aléatoire activée',
    'cd_shuffle_off': 'Lecture aléatoire désactivée',
    'playback_speed': 'Vitesse de lecture',
    'sleep_timer': 'Minuterie de sommeil',
    'sleep_timer_on': 'Minuterie activée',
    'sleep_timer_stops_in': 'La musique s\'arrête dans %1\$s',
    'sleep_timer_add_10': '+10 min',
    'sleep_timer_off': 'Désactiver',
    'sleep_timer_after_song_active': 'La musique s\'arrête à la fin de ce morceau',
    'sleep_timer_minutes': '%1\$d min',
    'sleep_timer_end_of_song': 'Fin du morceau',
    'sound_effects': 'Effets sonores',
    'effects_unsupported':
        'Cet appareil ne prend pas en charge les effets sonores supplémentaires.',
    'bass_boost': 'Renforcement des basses',
    'virtualizer': 'Son surround',
    'loudness_boost': 'Amplification du volume',
    'percent_value': '%1\$d %%',
    'stats_title': 'Statistiques d\'écoute',
    'stats_period_week': '7 jours',
    'stats_period_month': '30 jours',
    'stats_period_all': 'Depuis le début',
    'stats_plays': 'Écoutes',
    'stats_time': 'Temps d\'écoute',
    'stats_songs': 'Morceaux',
    'stats_top_songs': 'Morceaux les plus écoutés',
    'stats_top_artists': 'Artistes les plus écoutés',
    'stats_empty': 'Écoutez de la musique et vos statistiques apparaîtront ici. Un morceau compte après 30 secondes d\'écoute.',
    'stats_hours_minutes': '%1\$d h %2\$d min',
    'backup_title': 'Sauvegarde',
    'backup_description': 'Enregistrez vos favoris, playlists, compteurs d’écoute et historique dans un fichier, puis restaurez-les sur cet appareil ou un autre.',
    'backup_export': 'Sauvegarder',
    'backup_import': 'Restaurer',
    'backup_done': 'Sauvegarde enregistrée : %1\$d favoris et %2\$d playlists.',
    'backup_invalid_file': 'Ce fichier n\'est pas une sauvegarde BMusic.',
    'backup_failed': 'Un problème est survenu avec le fichier. Rien n\'a été modifié.',
    'restore_done':
        '%1\$d favoris, %2\$d nouvelles playlists et %3\$d morceaux de playlists restaurés.',
    'lyrics': 'Paroles',
    'lyrics_nothing_playing': 'Aucune lecture en cours',
    'lyrics_none': 'Pas de paroles pour ce morceau',
    'lyrics_none_hint': 'Les paroles enregistrées dans le fichier s\'affichent ici automatiquement. Vous pouvez aussi importer un fichier .lrc pour ce morceau.',
    'lyrics_import': 'Importer un fichier .lrc',
    'lyrics_replace': 'Remplacer les paroles',
    'lyrics_remove_imported': 'Supprimer les paroles importées',
    'lyrics_import_failed': 'Ce fichier ne contient pas de paroles lisibles par BMusic.',
    'playlist_rediscover': 'Redécouvrir',
    'playlist_never_played': 'Jamais écoutés',
    'widget_name': 'En cours de lecture',
    'widget_description': 'Le morceau en cours, avec les boutons lecture, précédent et suivant.',
    'widget_idle': 'Touchez pour ouvrir BMusic',
    'pref_replay_gain': 'Égalisation du volume (ReplayGain)',
    'pref_replay_gain_summary': 'Lit les morceaux à un volume homogène grâce aux balises ReplayGain. Les morceaux sans balises ne changent pas.',
    'replay_gain_off': 'Désactivé',
    'replay_gain_track': 'Par morceau',
    'replay_gain_album': 'Par album',
    'playlists_browsable': 'Playlists',
    'export_m3u': 'Exporter en M3U',
    'import_m3u': 'Importer M3U',
    'm3u_exported': 'Playlist exportée.',
    'm3u_invalid_file': 'Ce fichier n\'est pas une playlist M3U.',
    'm3u_no_songs_found': 'Aucun morceau de cette playlist n\'est sur cet appareil.',
    'm3u_failed': 'Un problème est survenu avec le fichier. Rien n\'a été modifié.',
    'effects_knob_hint': 'Tournez un bouton pour régler. Touchez deux fois pour réinitialiser.',
    'search_filter_all': 'Tout',
    'search_filter_songs': 'Morceaux',
    'search_filter_albums': 'Albums',
    'search_filter_artists': 'Artistes',
    'search_filter_playlists': 'Playlists',
    'search_filter_count': '%1\$s · %2\$d',
    'search_top_result': 'Meilleur résultat',
    'search_see_all': 'Tout voir',
    'search_recent': 'Recherches récentes',
    'search_clear_history': 'Effacer',
    'search_empty_title': 'Recherchez dans votre bibliothèque',
    'search_empty_message': 'Trouvez morceaux, albums, artistes et playlists en tapant.',
    'search_no_results_hint': 'Vérifiez l\'orthographe ou essayez moins de mots.',
    'search_type_song': 'Morceau · %1\$s',
    'search_type_album': 'Album · %1\$s',
    'search_type_artist': 'Artiste',
    'search_song_detail': '%1\$s · %2\$s',
    'cd_remove_recent_search': 'Retirer « %1\$s » des recherches récentes',
    'accent_custom': 'La couleur choisie',
    'pref_remember_last_tab_summary': 'Ouvrir sur le dernier onglet utilisé',
    'pref_hide_short_songs_summary': 'Écarte sonneries et notes vocales de la bibliothèque',
    'pref_shake_to_change_summary': 'Secouez le téléphone pour passer au morceau suivant',
    'pref_sound_fade_summary': 'Atténue les dernières secondes de chaque morceau',
    'settings_section_library': 'Bibliothèque',
    'settings_section_playback': 'Lecture',
    'settings_section_about': 'À propos',
    'about_version': 'Version %1\$s',
    'backup_import_summary': 'Fusionne une sauvegarde avec cet appareil. Rien n’est supprimé.',
    'stats_minutes': '%1\$d min',
    'stats_empty_title': 'Aucune écoute pour l\'instant',
    'stats_hero_caption': '%1\$s · %2\$s par jour en moyenne',
    'stats_activity': 'Activité',
    'stats_activity_none': 'Aucune écoute sur cette période',
    'stats_activity_selected': '%1\$s · %2\$s',
    'stats_activity_peak': 'Pic : %1\$s · %2\$s',
    'crash_report_title': 'Envoyer le rapport de plantage',
    'crash_report_summary':
        'BMusic s\'est fermé de façon inattendue. Partagez les détails pour qu\'il soit corrigé.',
    'crash_report_dismiss': 'Supprimer le rapport de plantage',
    'crash_report_subject': 'Rapport de plantage BMusic',
    'crash_report_share': 'Partager le rapport de plantage',
    'song_row_subtitle': '%1\$s · %2\$s',
    'detail_pause': 'Pause',
    'done': 'OK',
    'favourite': 'Favori',
    'cd_playlist_options': 'Options de la playlist',
    'playlist_empty_hint': 'Aucun morceau pour l\'instant.',
    'queue_up_next': 'À suivre',
    'nav_folders': 'Dossiers',
    'folder_internal_storage': 'Stockage interne',
    'folder_sd_card': 'Carte SD (%1\$s)',
    'edit_tags': 'Modifier les tags',
    'pref_transitions': 'Transitions entre morceaux',
    'pref_transitions_off_summary': 'Chaque morceau démarre juste après le précédent',
    'pref_transitions_fade_summary':
        'Le morceau se termine en fondu, puis le suivant démarre en fondu',
    'pref_transitions_crossfade_summary':
        'Le morceau suivant démarre pendant que le précédent s\'estompe',
    'transition_off': 'Non',
    'transition_fade': 'Fondu',
    'transition_crossfade': 'Fondu enchaîné',
    'pref_transition_length': 'Durée',
    'transition_seconds': '%d s',
    'pref_gapless_albums': 'Albums sans blanc',
    'pref_gapless_albums_summary': 'Pas de fondu entre les pistes d\'un album lues dans l\'ordre',
    'tag_editor_title': 'Modifier les tags',
    'tag_editor_save': 'Enregistrer',
    'tag_title': 'Titre',
    'tag_artist': 'Artiste',
    'tag_album': 'Album',
    'tag_album_artist': 'Artiste de l\'album',
    'tag_genre': 'Genre',
    'tag_year': 'Année',
    'tag_track': 'Piste',
    'tag_disc': 'Disque',
    'tag_lyrics': 'Paroles',
    'tag_change_picture': 'Changer l\'image',
    'tag_remove_picture': 'Retirer l\'image',
    'tag_error_year': 'Indiquez une année comme 1999',
    'tag_error_number': 'Indiquez un nombre comme 3',
    'tag_error_title': 'Un titre est nécessaire',
    'tag_editor_unsupported': 'Ce type de fichier ne peut pas être modifié.',
    'tag_editor_read_failed': 'Impossible de lire les tags de ce morceau.',
    'tag_editor_saved': 'Tags enregistrés',
    'tag_editor_save_failed': 'Échec de l\'enregistrement : %1\$s',
    'tag_editor_permission_denied': 'BMusic n\'a pas été autorisé à modifier ce fichier.',
    'tag_editor_discard_title': 'Abandonner les modifications ?',
    'tag_editor_discard_body': 'Vos modifications de ce morceau seront perdues.',
    'tag_editor_discard': 'Abandonner',
    'tag_editor_keep_editing': 'Continuer',
    'cd_open_player': 'ouvrir le lecteur',
    'seek_position': '%1\$s sur %2\$s',
    'shortcuts_title': 'Raccourcis clavier',
    'shortcuts_summary': 'Pour les tablettes et Chromebooks avec clavier',
    'shortcut_play_pause': 'Lecture ou pause',
    'shortcut_next': 'Morceau suivant',
    'shortcut_previous': 'Morceau précédent',
    'shortcut_seek': 'Avancer / reculer de 10 secondes',
    'shortcut_search': 'Rechercher',
    'greeting_morning': 'Bonjour',
    'greeting_afternoon': 'Bon après-midi',
    'greeting_evening': 'Bonsoir',
    'unknown_artist': 'Artiste inconnu',
    'cd_queue_panel': 'File d\'attente, paroles et égaliseur',
    'player_welcome_title': 'Choisissez quelque chose à écouter',
    'player_welcome_body':
        'Choisissez un titre dans votre bibliothèque ou laissez BMusic tout mélanger.',
    'player_welcome_browse': 'Parcourir les titres',
    'shuffle_all': 'Tout en aléatoire',
    'music_folders': 'Dossiers de musique',
    'music_folders_summary': 'BMusic cherche les morceaux dans ces dossiers et tout leur contenu',
    'music_folder_default': 'Votre dossier Musique',
    'music_folder_missing': 'Indisponible pour le moment',
    'music_folder_add': 'Ajouter un dossier',
    'music_folder_remove': 'Retirer %1\$s',
    'music_folder_covered': 'Ce dossier est déjà inclus',
    'music_folder_failed': 'BMusic ne peut pas ouvrir ce dossier',
    'library_rescan': 'Rechercher de la nouvelle musique',
    'library_rescan_summary': 'Détecte les fichiers ajoutés, modifiés et supprimés',
    'library_scanning': 'Recherche… %1\$d fichiers',
    'library_empty_body_desktop': 'Placez des fichiers audio dans votre dossier Musique ou ajoutez un autre dossier dans les Paramètres.',
    'crash_report_summary_desktop':
        'BMusic a rencontré un problème. Copiez les détails pour qu’il puisse être corrigé.',
    'crash_report_copied': 'Rapport d’incident copié',
    'sound_preset_custom': 'Personnalisé',
    'show_in_folder': 'Afficher dans le dossier',
  },
  'ja': {
    'app_name': 'BMusic',
    'initializing': '初期化中…',
    'fetching_songs': '曲を取得しています。しばらくお待ちください…',
    'unknown': '不明',
    'back': '戻る',
    'cancel': 'キャンセル',
    'save': '保存',
    'play': '再生',
    'shuffle': 'シャッフル',
    'edit': '編集',
    'delete': '削除',
    'remove': '削除',
    'rename': '名前を変更',
    'open': '開く',
    'add_songs': '曲を追加',
    'confirm': '確認',
    'dismiss': '閉じる',
    'nav_playlists': 'プレイリスト',
    'nav_songs': '曲',
    'nav_albums': 'アルバム',
    'nav_artists': 'アーティスト',
    'settings': '設定',
    'appearance': '外観',
    'accent_color': 'アクセントカラー',
    'general': '全般',
    'language': '言語',
    'lang_english': '英語',
    'lang_japanese': '日本語',
    'lang_spanish': 'スペイン語',
    'lang_french': 'フランス語',
    'lang_chinese': '中国語',
    'pref_remember_last_tab': '最後に開いたタブを記憶する',
    'pref_hide_short_songs': '短い曲を非表示にする（1分未満）',
    'pref_shake_to_change': '振って曲を変更',
    'pref_sound_fade': '曲の終了時にフェードアウト',
    'now_playing': '再生中',
    'queue': 'キュー',
    'equalizer': 'イコライザー',
    'playlist_favourites': 'お気に入り',
    'playlist_recently_added': '最近追加された曲',
    'playlist_most_played': 'よく聴く曲',
    'playlist_recently_played': '最近再生した曲',
    'custom_playlists': 'カスタムプレイリスト',
    'search_songs': '曲を検索',
    'songs_count': '曲(%d)',
    'playlist_details': '%1\$d 曲 - %2\$s',
    'create_playlist': 'プレイリストを作成',
    'add_custom_playlist': 'カスタムプレイリストを追加',
    'playlist_name': 'プレイリスト名',
    'specify_playlist_name': 'プレイリスト名を入力してください',
    'btn_create': '作成',
    'song_s_count': '%d 曲',
    'artist_album_details': '%1\$d アルバム - %2\$d 曲',
    'play_all': 'すべて再生',
    'filter_song_list': '曲リストをフィルタリング',
    'selected_count': '選択済み: %d',
    'artist_label': 'アーティスト: %s',
    'album_label': 'アルバム: %s',
    'song_detail_label': '%1\$s • %2\$s',
    'error_unexpected': '予期しないエラーが発生しました。もう一度お試しください',
    'error_album_not_found': 'ID %d のアルバムが見つかりません',
    'error_artist_not_found': 'ID %d のアーティストが見つかりません',
    'error_storage_permission': '曲リストを読み込むにはストレージ権限が必要です',
    'delete_confirmation_title': '削除の確認',
    'delete_playlist_message': '%s プレイリストを削除してもよろしいですか？',
    'library_root': 'ライブラリ',
    'songs_browsable': '曲',
    'albums_browsable': 'アルバム',
    'artists_browsable': 'アーティスト',
    'permission_title': '音楽へのアクセスを許可',
    'permission_body': '音楽を表示・再生するには、このデバイスの音声ファイルを読み取る権限が必要です。',
    'permission_grant': 'アクセスを許可',
    'open_settings': '設定を開く',
    'retry': '再試行',
    'error_title': '問題が発生しました',
    'library_empty_title': '音楽が見つかりません',
    'library_empty_body': 'このデバイスに音声ファイルをコピーすると、ここに自動的に表示されます。',
    'error_cannot_play': '「%1\$s」を再生できません。スキップします。',
    'error_cannot_play_generic': 'この曲は再生できません。',
    'player_unavailable': 'プレーヤーに接続できません。もう一度お試しください。',
    'cd_play': '再生',
    'cd_pause': '一時停止',
    'cd_next': '次の曲',
    'cd_previous': '前の曲',
    'cd_forward': '10秒早送り',
    'cd_rewind': '10秒巻き戻し',
    'accent_dynamic': '壁紙に合わせる',
    'add_to_favourites': 'お気に入りに追加',
    'remove_from_favourites': 'お気に入りから削除',
    'add_to_playlist': 'プレイリストに追加',
    'add_to_queue': 'キューに追加',
    'added_to_playlist': '%1\$s に追加しました',
    'added_to_queue': '「%1\$s」をキューに追加しました',
    'playing_next': '「%1\$s」を次に再生します',
    'play_next': '次に再生',
    'go_to_album': 'アルバムへ移動',
    'go_to_artist': 'アーティストへ移動',
    'share': '共有',
    'remove_from_playlist': 'プレイリストから削除',
    'new_playlist': '新しいプレイリスト',
    'rename_playlist': 'プレイリスト名を変更',
    'no_custom_playlists': 'プレイリストはまだありません。＋をタップして作成します。',
    'select_all': 'すべて選択',
    'save_as_playlist': 'プレイリストとして保存',
    'saved_as_playlist': '%1\$s として保存しました',
    'clear_queue': 'キューをクリア',
    'clear_queue_message': 'キューからすべての曲を削除しますか？再生は停止します。',
    'search': '検索',
    'search_library_hint': '曲・アルバム・アーティスト・プレイリストを検索',
    'search_no_results': '「%1\$s」に一致する結果はありません',
    'clear_search': '検索をクリア',
    'sort_by': '並べ替え: %1\$s',
    'sort_title': 'タイトル',
    'sort_artist': 'アーティスト',
    'sort_album': 'アルバム',
    'sort_date_added': '追加日（新しい順）',
    'sort_duration': '長い順',
    'playing_tab': '再生中',
    'language_system_default': 'システムのデフォルト',
    'cd_now_playing': '再生中',
    'cd_song_options': '曲のオプション',
    'cd_remove_from_queue': 'キューから削除',
    'cd_reorder': 'ドラッグで並べ替え',
    'cd_repeat_off': 'リピートオフ',
    'cd_repeat_all': '全曲リピート',
    'cd_repeat_one': '1曲リピート',
    'cd_shuffle_on': 'シャッフルオン',
    'cd_shuffle_off': 'シャッフルオフ',
    'playback_speed': '再生速度',
    'sleep_timer': 'スリープタイマー',
    'sleep_timer_on': 'スリープタイマー作動中',
    'sleep_timer_stops_in': '%1\$s 後に停止します',
    'sleep_timer_add_10': '+10分',
    'sleep_timer_off': 'オフにする',
    'sleep_timer_after_song_active': 'この曲が終わると停止します',
    'sleep_timer_minutes': '%1\$d分',
    'sleep_timer_end_of_song': '曲の終わり',
    'sound_effects': 'サウンドエフェクト',
    'effects_unsupported': 'この端末は追加のサウンドエフェクトに対応していません。',
    'bass_boost': '低音ブースト',
    'virtualizer': 'サラウンド',
    'loudness_boost': '音量ブースト',
    'percent_value': '%1\$d%%',
    'stats_title': '再生統計',
    'stats_period_week': '7日間',
    'stats_period_month': '30日間',
    'stats_period_all': '全期間',
    'stats_plays': '再生回数',
    'stats_time': '再生時間',
    'stats_songs': '曲数',
    'stats_top_songs': 'よく聴いた曲',
    'stats_top_artists': 'よく聴いたアーティスト',
    'stats_empty': '音楽を再生するとここに統計が表示されます。30秒以上聴いた曲がカウントされます。',
    'stats_hours_minutes': '%1\$d時間%2\$d分',
    'backup_title': 'バックアップ',
    'backup_description': 'お気に入り、プレイリスト、再生回数、再生履歴をファイルに保存し、このデバイスまたは別のデバイスで復元できます。',
    'backup_export': 'バックアップ',
    'backup_import': '復元',
    'backup_done': 'バックアップを保存しました：お気に入り %1\$d 件、プレイリスト %2\$d 件。',
    'backup_invalid_file': 'このファイルは BMusic のバックアップではありません。',
    'backup_failed': 'ファイルで問題が発生しました。変更はありません。',
    'restore_done': 'お気に入り %1\$d 件、新しいプレイリスト %2\$d 件、プレイリストの曲 %3\$d 曲を復元しました。',
    'lyrics': '歌詞',
    'lyrics_nothing_playing': '再生中の曲はありません',
    'lyrics_none': 'この曲の歌詞はありません',
    'lyrics_none_hint': '曲ファイルに保存された歌詞は自動で表示されます。この曲用の .lrc ファイルを読み込むこともできます。',
    'lyrics_import': '.lrc ファイルを読み込む',
    'lyrics_replace': '歌詞を置き換える',
    'lyrics_remove_imported': '読み込んだ歌詞を削除',
    'lyrics_import_failed': 'このファイルには BMusic が読める歌詞がありません。',
    'playlist_rediscover': '再発見',
    'playlist_never_played': '未再生',
    'widget_name': '再生中',
    'widget_description': '再生中の曲と、再生・前へ・次へボタン。',
    'widget_idle': 'タップして BMusic を開く',
    'pref_replay_gain': '音量の均一化（ReplayGain）',
    'pref_replay_gain_summary': 'ReplayGain タグを使って曲の音量をそろえます。タグのない曲はそのまま再生されます。',
    'replay_gain_off': 'オフ',
    'replay_gain_track': '曲ごと',
    'replay_gain_album': 'アルバムごと',
    'playlists_browsable': 'プレイリスト',
    'export_m3u': 'M3U として書き出す',
    'import_m3u': 'M3U を読み込む',
    'm3u_exported': 'プレイリストを書き出しました。',
    'm3u_invalid_file': 'このファイルは M3U プレイリストではありません。',
    'm3u_no_songs_found': 'そのプレイリストの曲はこの端末にありません。',
    'm3u_failed': 'ファイルで問題が発生しました。変更はありません。',
    'effects_knob_hint': 'ノブを回して調整します。ダブルタップでリセット。',
    'search_filter_all': 'すべて',
    'search_filter_songs': '曲',
    'search_filter_albums': 'アルバム',
    'search_filter_artists': 'アーティスト',
    'search_filter_playlists': 'プレイリスト',
    'search_filter_count': '%1\$s · %2\$d',
    'search_top_result': 'トップの結果',
    'search_see_all': 'すべて表示',
    'search_recent': '最近の検索',
    'search_clear_history': '消去',
    'search_empty_title': 'ライブラリを検索',
    'search_empty_message': '入力すると曲・アルバム・アーティスト・プレイリストが見つかります。',
    'search_no_results_hint': 'つづりを確認するか、語を減らしてみてください。',
    'search_type_song': '曲 · %1\$s',
    'search_type_album': 'アルバム · %1\$s',
    'search_type_artist': 'アーティスト',
    'search_song_detail': '%1\$s · %2\$s',
    'cd_remove_recent_search': '「%1\$s」を最近の検索から削除',
    'accent_custom': '選んだ色',
    'pref_remember_last_tab_summary': '前回使ったタブで開きます',
    'pref_hide_short_songs_summary': '着信音やボイスメモをライブラリから除外します',
    'pref_shake_to_change_summary': '端末を振ると次の曲へ移ります',
    'pref_sound_fade_summary': '曲の最後の数秒をフェードアウトします',
    'settings_section_library': 'ライブラリ',
    'settings_section_playback': '再生',
    'settings_section_about': '情報',
    'about_version': 'バージョン %1\$s',
    'backup_import_summary': 'バックアップをこのデバイスのデータに統合します。何も削除されません。',
    'stats_minutes': '%1\$d分',
    'stats_empty_title': 'まだ再生がありません',
    'stats_hero_caption': '%1\$s · 1日平均 %2\$s',
    'stats_activity': 'アクティビティ',
    'stats_activity_none': 'この期間の再生はありません',
    'stats_activity_selected': '%1\$s · %2\$s',
    'stats_activity_peak': '最多: %1\$s · %2\$s',
    'crash_report_title': 'クラッシュレポートを送信',
    'crash_report_summary': 'BMusic が予期せず終了しました。修正のために詳細を共有してください。',
    'crash_report_dismiss': 'クラッシュレポートを削除',
    'crash_report_subject': 'BMusic クラッシュレポート',
    'crash_report_share': 'クラッシュレポートを共有',
    'song_row_subtitle': '%1\$s · %2\$s',
    'detail_pause': '一時停止',
    'done': '完了',
    'favourite': 'お気に入り',
    'cd_playlist_options': 'プレイリストのオプション',
    'playlist_empty_hint': 'まだ曲がありません。',
    'queue_up_next': '次に再生',
    'nav_folders': 'フォルダ',
    'folder_internal_storage': '内部ストレージ',
    'folder_sd_card': 'SD カード (%1\$s)',
    'edit_tags': 'タグを編集',
    'pref_transitions': '曲のつなぎ',
    'pref_transitions_off_summary': '前の曲のすぐ後に次の曲を再生',
    'pref_transitions_fade_summary': '終わる曲をフェードアウトし、次の曲をフェードイン',
    'pref_transitions_crossfade_summary': '終わる曲のフェードアウト中に次の曲を開始',
    'transition_off': 'オフ',
    'transition_fade': 'フェード',
    'transition_crossfade': 'クロスフェード',
    'pref_transition_length': '長さ',
    'transition_seconds': '%d 秒',
    'pref_gapless_albums': 'アルバムはギャップレス',
    'pref_gapless_albums_summary': 'アルバムを曲順に再生するときはクロスフェードしない',
    'tag_editor_title': 'タグを編集',
    'tag_editor_save': '保存',
    'tag_title': 'タイトル',
    'tag_artist': 'アーティスト',
    'tag_album': 'アルバム',
    'tag_album_artist': 'アルバムアーティスト',
    'tag_genre': 'ジャンル',
    'tag_year': '年',
    'tag_track': 'トラック',
    'tag_disc': 'ディスク',
    'tag_lyrics': '歌詞',
    'tag_change_picture': '画像を変更',
    'tag_remove_picture': '画像を削除',
    'tag_error_year': '1999 のような年を入力',
    'tag_error_number': '3 のような数字を入力',
    'tag_error_title': 'タイトルが必要です',
    'tag_editor_unsupported': 'この種類のファイルは編集できません。',
    'tag_editor_read_failed': 'この曲のタグを読み取れませんでした。',
    'tag_editor_saved': 'タグを保存しました',
    'tag_editor_save_failed': 'タグを保存できませんでした: %1\$s',
    'tag_editor_permission_denied': 'このファイルの変更が許可されませんでした。',
    'tag_editor_discard_title': '変更を破棄しますか？',
    'tag_editor_discard_body': 'この曲への変更は失われます。',
    'tag_editor_discard': '破棄',
    'tag_editor_keep_editing': '編集を続ける',
    'cd_open_player': 'プレーヤーを開く',
    'seek_position': '%2\$s 中 %1\$s',
    'shortcuts_title': 'キーボード ショートカット',
    'shortcuts_summary': 'キーボード付きのタブレットや Chromebook 向け',
    'shortcut_play_pause': '再生 / 一時停止',
    'shortcut_next': '次の曲',
    'shortcut_previous': '前の曲',
    'shortcut_seek': '10 秒進む / 戻る',
    'shortcut_search': '検索',
    'greeting_morning': 'おはようございます',
    'greeting_afternoon': 'こんにちは',
    'greeting_evening': 'こんばんは',
    'unknown_artist': '不明なアーティスト',
    'cd_queue_panel': 'キュー、歌詞、イコライザー',
    'player_welcome_title': '再生する曲を選びましょう',
    'player_welcome_body': 'ライブラリから曲を選ぶか、BMusicにすべてシャッフルさせましょう。',
    'player_welcome_browse': '曲を見る',
    'shuffle_all': 'すべてシャッフル',
    'music_folders': '音楽フォルダー',
    'music_folders_summary': 'これらのフォルダーとその中身から曲を探します',
    'music_folder_default': 'ミュージックフォルダー',
    'music_folder_missing': '現在利用できません',
    'music_folder_add': 'フォルダーを追加',
    'music_folder_remove': '%1\$s を削除',
    'music_folder_covered': 'そのフォルダーはすでに含まれています',
    'music_folder_failed': 'そのフォルダーを開けません',
    'library_rescan': '新しい音楽をスキャン',
    'library_rescan_summary': '追加・変更・削除されたファイルを反映します',
    'library_scanning': 'スキャン中… %1\$d ファイル',
    'library_empty_body_desktop': 'ミュージックフォルダーに音声ファイルを入れるか、設定で別のフォルダーを追加してください。',
    'crash_report_summary_desktop': 'BMusic で問題が発生しました。修正できるように詳細をコピーしてください。',
    'crash_report_copied': 'クラッシュレポートをコピーしました',
    'sound_preset_custom': 'カスタム',
    'show_in_folder': 'フォルダーで表示',
  },
  'zh': {
    'app_name': 'BMusic',
    'initializing': '初始化…',
    'fetching_songs': '正在获取歌曲，请稍候…',
    'unknown': '未知',
    'back': '返回',
    'cancel': '取消',
    'save': '保存',
    'play': '播放',
    'shuffle': '随机播放',
    'edit': '编辑',
    'delete': '删除',
    'remove': '移除',
    'rename': '重命名',
    'open': '打开',
    'add_songs': '添加歌曲',
    'confirm': '确认',
    'dismiss': '取消',
    'nav_playlists': '播放列表',
    'nav_songs': '歌曲',
    'nav_albums': '专辑',
    'nav_artists': '艺术家',
    'settings': '设置',
    'appearance': '外观',
    'accent_color': '主题颜色',
    'general': '常规',
    'language': '语言',
    'lang_english': '英语',
    'lang_japanese': '日语',
    'lang_spanish': '西班牙语',
    'lang_french': '法语',
    'lang_chinese': '中文',
    'pref_remember_last_tab': '记住上次打开的标签页',
    'pref_hide_short_songs': '隐藏短歌曲（< 1分钟）',
    'pref_shake_to_change': '摇一摇切歌',
    'pref_sound_fade': '歌曲结束时声音淡出',
    'now_playing': '正在播放',
    'queue': '队列',
    'equalizer': '均衡器',
    'playlist_favourites': '最爱',
    'playlist_recently_added': '最近添加',
    'playlist_most_played': '播放最多',
    'playlist_recently_played': '最近播放',
    'custom_playlists': '自定义播放列表',
    'search_songs': '搜索歌曲',
    'songs_count': '歌曲(%d)',
    'playlist_details': '%1\$d 首歌曲 - %2\$s',
    'create_playlist': '创建播放列表',
    'add_custom_playlist': '添加自定义播放列表',
    'playlist_name': '播放列表名称',
    'specify_playlist_name': '指定播放列表名称',
    'btn_create': '创建',
    'song_s_count': '%d 首歌曲',
    'artist_album_details': '%1\$d 张专辑 - %2\$d 首歌曲',
    'play_all': '全部播放',
    'filter_song_list': '过滤歌曲列表',
    'selected_count': '已选择: %d',
    'artist_label': '艺术家: %s',
    'album_label': '专辑: %s',
    'song_detail_label': '%1\$s • %2\$s',
    'error_unexpected': '遇到意外错误，请重试',
    'error_album_not_found': '找不到 ID 为 %d 的专辑',
    'error_artist_not_found': '找不到 ID 为 %d 的艺术家',
    'error_storage_permission': '需要存储权限才能加载歌曲列表',
    'delete_confirmation_title': '删除确认',
    'delete_playlist_message': '您确定要删除 %s 播放列表吗？',
    'library_root': '音乐库',
    'songs_browsable': '歌曲',
    'albums_browsable': '专辑',
    'artists_browsable': '艺术家',
    'permission_title': '允许访问你的音乐',
    'permission_body': 'BMusic 需要读取此设备上音频文件的权限，才能显示和播放你的音乐。',
    'permission_grant': '允许访问',
    'open_settings': '打开设置',
    'retry': '重试',
    'error_title': '出现问题',
    'library_empty_title': '未找到音乐',
    'library_empty_body': '将音频文件复制到此设备后，它们会自动显示在这里。',
    'error_cannot_play': '无法播放“%1\$s”，已跳过。',
    'error_cannot_play_generic': '无法播放此曲目。',
    'player_unavailable': '无法连接到播放器，请重试。',
    'cd_play': '播放',
    'cd_pause': '暂停',
    'cd_next': '下一首',
    'cd_previous': '上一首',
    'cd_forward': '快进 10 秒',
    'cd_rewind': '后退 10 秒',
    'accent_dynamic': '跟随壁纸',
    'add_to_favourites': '添加到收藏',
    'remove_from_favourites': '从收藏中移除',
    'add_to_playlist': '添加到播放列表',
    'add_to_queue': '添加到队列',
    'added_to_playlist': '已添加到 %1\$s',
    'added_to_queue': '已将“%1\$s”添加到队列',
    'playing_next': '接下来播放“%1\$s”',
    'play_next': '下一首播放',
    'go_to_album': '转到专辑',
    'go_to_artist': '转到艺人',
    'share': '分享',
    'remove_from_playlist': '从播放列表中移除',
    'new_playlist': '新建播放列表',
    'rename_playlist': '重命名播放列表',
    'no_custom_playlists': '还没有播放列表。点按 + 创建一个。',
    'select_all': '全选',
    'save_as_playlist': '保存为播放列表',
    'saved_as_playlist': '已保存为 %1\$s',
    'clear_queue': '清空队列',
    'clear_queue_message': '要从队列中移除所有歌曲吗？播放将停止。',
    'search': '搜索',
    'search_library_hint': '搜索歌曲、专辑、艺人和播放列表',
    'search_no_results': '没有找到“%1\$s”的结果',
    'clear_search': '清除搜索',
    'sort_by': '排序：%1\$s',
    'sort_title': '标题',
    'sort_artist': '艺人',
    'sort_album': '专辑',
    'sort_date_added': '最近添加',
    'sort_duration': '时长最长优先',
    'playing_tab': '正在播放',
    'language_system_default': '跟随系统',
    'cd_now_playing': '正在播放',
    'cd_song_options': '歌曲选项',
    'cd_remove_from_queue': '从队列中移除',
    'cd_reorder': '拖动以重新排序',
    'cd_repeat_off': '关闭重复',
    'cd_repeat_all': '全部重复',
    'cd_repeat_one': '单曲重复',
    'cd_shuffle_on': '随机播放已开启',
    'cd_shuffle_off': '随机播放已关闭',
    'playback_speed': '播放速度',
    'sleep_timer': '睡眠定时器',
    'sleep_timer_on': '睡眠定时器已开启',
    'sleep_timer_stops_in': '音乐将在 %1\$s 后停止',
    'sleep_timer_add_10': '+10 分钟',
    'sleep_timer_off': '关闭',
    'sleep_timer_after_song_active': '本曲结束后停止播放',
    'sleep_timer_minutes': '%1\$d 分钟',
    'sleep_timer_end_of_song': '本曲结束时',
    'sound_effects': '音效',
    'effects_unsupported': '此设备不支持额外音效。',
    'bass_boost': '低音增强',
    'virtualizer': '环绕声',
    'loudness_boost': '响度增强',
    'percent_value': '%1\$d%%',
    'stats_title': '收听统计',
    'stats_period_week': '7 天',
    'stats_period_month': '30 天',
    'stats_period_all': '全部',
    'stats_plays': '播放次数',
    'stats_time': '收听时长',
    'stats_songs': '歌曲数',
    'stats_top_songs': '最常听的歌曲',
    'stats_top_artists': '最常听的艺人',
    'stats_empty': '播放音乐后，统计信息会显示在这里。收听满 30 秒的歌曲才会计入。',
    'stats_hours_minutes': '%1\$d 小时 %2\$d 分',
    'backup_title': '备份',
    'backup_description': '将收藏、播放列表、播放次数和收听记录保存到文件，然后在此设备或其他设备上恢复。',
    'backup_export': '备份',
    'backup_import': '恢复',
    'backup_done': '备份已保存：%1\$d 首收藏，%2\$d 个播放列表。',
    'backup_invalid_file': '此文件不是 BMusic 备份。',
    'backup_failed': '文件出现问题，未做任何更改。',
    'restore_done': '已恢复 %1\$d 首收藏、%2\$d 个新播放列表和 %3\$d 首播放列表歌曲。',
    'lyrics': '歌词',
    'lyrics_nothing_playing': '当前没有播放',
    'lyrics_none': '这首歌没有歌词',
    'lyrics_none_hint': '歌曲文件中保存的歌词会自动显示在这里。你也可以为这首歌导入 .lrc 文件。',
    'lyrics_import': '导入 .lrc 文件',
    'lyrics_replace': '替换歌词',
    'lyrics_remove_imported': '移除导入的歌词',
    'lyrics_import_failed': '该文件中没有 BMusic 能读取的歌词。',
    'playlist_rediscover': '重温',
    'playlist_never_played': '从未播放',
    'widget_name': '正在播放',
    'widget_description': '正在播放的歌曲，以及播放、上一首和下一首按钮。',
    'widget_idle': '点按打开 BMusic',
    'pref_replay_gain': '音量均衡（ReplayGain）',
    'pref_replay_gain_summary': '使用 ReplayGain 标签让歌曲音量一致。没有标签的歌曲保持不变。',
    'replay_gain_off': '关闭',
    'replay_gain_track': '按歌曲',
    'replay_gain_album': '按专辑',
    'playlists_browsable': '播放列表',
    'export_m3u': '导出为 M3U',
    'import_m3u': '导入 M3U',
    'm3u_exported': '播放列表已导出。',
    'm3u_invalid_file': '该文件不是 M3U 播放列表。',
    'm3u_no_songs_found': '该播放列表中的歌曲都不在此设备上。',
    'm3u_failed': '文件出现问题，未做任何更改。',
    'effects_knob_hint': '旋转旋钮进行调节，双击可重置。',
    'search_filter_all': '全部',
    'search_filter_songs': '歌曲',
    'search_filter_albums': '专辑',
    'search_filter_artists': '艺人',
    'search_filter_playlists': '播放列表',
    'search_filter_count': '%1\$s · %2\$d',
    'search_top_result': '最佳结果',
    'search_see_all': '查看全部',
    'search_recent': '最近搜索',
    'search_clear_history': '清除',
    'search_empty_title': '搜索你的音乐库',
    'search_empty_message': '输入即可查找歌曲、专辑、艺人和播放列表。',
    'search_no_results_hint': '请检查拼写或减少关键词。',
    'search_type_song': '歌曲 · %1\$s',
    'search_type_album': '专辑 · %1\$s',
    'search_type_artist': '艺人',
    'search_song_detail': '%1\$s · %2\$s',
    'cd_remove_recent_search': '从最近搜索中移除“%1\$s”',
    'accent_custom': '你选择的颜色',
    'pref_remember_last_tab_summary': '打开时显示上次使用的标签页',
    'pref_hide_short_songs_summary': '让铃声和语音备忘不出现在音乐库中',
    'pref_shake_to_change_summary': '摇动手机切换到下一首',
    'pref_sound_fade_summary': '每首歌最后几秒逐渐淡出',
    'settings_section_library': '音乐库',
    'settings_section_playback': '播放',
    'settings_section_about': '关于',
    'about_version': '版本 %1\$s',
    'backup_import_summary': '将备份文件合并到此设备。不会删除任何内容。',
    'stats_minutes': '%1\$d 分钟',
    'stats_empty_title': '暂无收听记录',
    'stats_hero_caption': '%1\$s · 平均每天 %2\$s',
    'stats_activity': '活动',
    'stats_activity_none': '此期间没有播放',
    'stats_activity_selected': '%1\$s · %2\$s',
    'stats_activity_peak': '最多：%1\$s · %2\$s',
    'crash_report_title': '发送崩溃报告',
    'crash_report_summary': 'BMusic 意外关闭。分享详细信息以便修复。',
    'crash_report_dismiss': '删除崩溃报告',
    'crash_report_subject': 'BMusic 崩溃报告',
    'crash_report_share': '分享崩溃报告',
    'song_row_subtitle': '%1\$s · %2\$s',
    'detail_pause': '暂停',
    'done': '完成',
    'favourite': '收藏',
    'cd_playlist_options': '播放列表选项',
    'playlist_empty_hint': '这里还没有歌曲。',
    'queue_up_next': '接下来播放',
    'nav_folders': '文件夹',
    'folder_internal_storage': '内部存储',
    'folder_sd_card': 'SD 卡 (%1\$s)',
    'edit_tags': '编辑标签',
    'pref_transitions': '歌曲过渡',
    'pref_transitions_off_summary': '每首歌在上一首结束后立即开始',
    'pref_transitions_fade_summary': '结束的歌曲淡出，下一首淡入',
    'pref_transitions_crossfade_summary': '下一首在上一首淡出时开始',
    'transition_off': '关闭',
    'transition_fade': '淡入淡出',
    'transition_crossfade': '交叉淡化',
    'pref_transition_length': '时长',
    'transition_seconds': '%d 秒',
    'pref_gapless_albums': '专辑无缝播放',
    'pref_gapless_albums_summary': '按顺序播放专辑曲目时不交叉淡化',
    'tag_editor_title': '编辑标签',
    'tag_editor_save': '保存',
    'tag_title': '标题',
    'tag_artist': '艺人',
    'tag_album': '专辑',
    'tag_album_artist': '专辑艺人',
    'tag_genre': '流派',
    'tag_year': '年份',
    'tag_track': '音轨',
    'tag_disc': '碟片',
    'tag_lyrics': '歌词',
    'tag_change_picture': '更换图片',
    'tag_remove_picture': '移除图片',
    'tag_error_year': '请输入年份，如 1999',
    'tag_error_number': '请输入数字，如 3',
    'tag_error_title': '需要标题',
    'tag_editor_unsupported': '无法编辑此类型的文件。',
    'tag_editor_read_failed': '无法读取此歌曲的标签。',
    'tag_editor_saved': '标签已保存',
    'tag_editor_save_failed': '无法保存标签：%1\$s',
    'tag_editor_permission_denied': 'BMusic 未获准修改此文件。',
    'tag_editor_discard_title': '放弃更改？',
    'tag_editor_discard_body': '您对此歌曲的修改将丢失。',
    'tag_editor_discard': '放弃',
    'tag_editor_keep_editing': '继续编辑',
    'cd_open_player': '打开播放器',
    'seek_position': '%1\$s / %2\$s',
    'shortcuts_title': '键盘快捷键',
    'shortcuts_summary': '适用于带键盘的平板电脑和 Chromebook',
    'shortcut_play_pause': '播放或暂停',
    'shortcut_next': '下一首',
    'shortcut_previous': '上一首',
    'shortcut_seek': '前进 / 后退 10 秒',
    'shortcut_search': '搜索',
    'greeting_morning': '早上好',
    'greeting_afternoon': '下午好',
    'greeting_evening': '晚上好',
    'unknown_artist': '未知艺人',
    'cd_queue_panel': '队列、歌词和均衡器',
    'player_welcome_title': '选点什么来播放',
    'player_welcome_body': '从音乐库中选一首歌，或让 BMusic 随机播放全部歌曲。',
    'player_welcome_browse': '浏览歌曲',
    'shuffle_all': '全部随机播放',
    'music_folders': '音乐文件夹',
    'music_folders_summary': 'BMusic 会在这些文件夹及其所有子文件夹中查找歌曲',
    'music_folder_default': '您的“音乐”文件夹',
    'music_folder_missing': '当前不可用',
    'music_folder_add': '添加文件夹',
    'music_folder_remove': '移除 %1\$s',
    'music_folder_covered': '该文件夹已包含在内',
    'music_folder_failed': 'BMusic 无法打开该文件夹',
    'library_rescan': '扫描新音乐',
    'library_rescan_summary': '检测新增、更改和删除的文件',
    'library_scanning': '正在扫描… %1\$d 个文件',
    'library_empty_body_desktop': '将音频文件放入“音乐”文件夹，或在设置中添加其他文件夹。',
    'crash_report_summary_desktop': 'BMusic 遇到了问题。请复制详细信息以便修复。',
    'crash_report_copied': '崩溃报告已复制',
    'sound_preset_custom': '自定义',
    'show_in_folder': '在文件夹中显示',
  },
};

const _plurals = <String, Map<String, Map<String, String>>>{
  'en': {
    'played_times': {'one': 'Played %d time', 'other': 'Played %d times'},
    'queue_count': {'one': '%d song in the queue', 'other': '%d songs in the queue'},
    'song_count': {'one': '%d song', 'other': '%d songs'},
    'search_section_songs': {'one': 'Song', 'other': 'Songs (%d)'},
    'search_section_albums': {'one': 'Album', 'other': 'Albums (%d)'},
    'search_section_artists': {'one': 'Artist', 'other': 'Artists (%d)'},
    'search_section_playlists': {'one': 'Playlist', 'other': 'Playlists (%d)'},
    'stats_play_count': {'one': '%d play', 'other': '%d plays'},
    'restore_missing': {
      'one': '%d song from the backup is not on this device.',
      'other': '%d songs from the backup are not on this device.',
    },
    'restore_lyrics': {
      'one': '%d song\'s lyrics restored.',
      'other': 'Lyrics for %d songs restored.',
    },
    'm3u_imported': {
      'one': 'Created “%1\$s” with %2\$d song.',
      'other': 'Created “%1\$s” with %2\$d songs.',
    },
    'm3u_missing': {
      'one': '%d song in the file is not on this device.',
      'other': '%d songs in the file are not on this device.',
    },
    'search_songs_count': {'one': '%d song', 'other': '%d songs'},
    'search_albums_count': {'one': '%d album', 'other': '%d albums'},
    'playlist_count': {'one': '%d playlist', 'other': '%d playlists'},
    'folder_count': {'one': '%d folder', 'other': '%d folders'},
  },
  'es': {
    'played_times': {'one': 'Reproducida %d vez', 'other': 'Reproducida %d veces'},
    'queue_count': {'one': '%d canción en la cola', 'other': '%d canciones en la cola'},
    'song_count': {'one': '%d canción', 'other': '%d canciones'},
    'search_section_songs': {'one': 'Canción', 'other': 'Canciones (%d)'},
    'search_section_albums': {'one': 'Álbum', 'other': 'Álbumes (%d)'},
    'search_section_artists': {'one': 'Artista', 'other': 'Artistas (%d)'},
    'search_section_playlists': {'one': 'Lista', 'other': 'Listas (%d)'},
    'stats_play_count': {'one': '%d reproducción', 'other': '%d reproducciones'},
    'restore_missing': {
      'one': '%d canción de la copia no está en este dispositivo.',
      'other': '%d canciones de la copia no están en este dispositivo.',
    },
    'restore_lyrics': {
      'one': 'Se restauró la letra de %d canción.',
      'other': 'Se restauró la letra de %d canciones.',
    },
    'm3u_imported': {
      'one': 'Se creó «%1\$s» con %2\$d canción.',
      'other': 'Se creó «%1\$s» con %2\$d canciones.',
    },
    'm3u_missing': {
      'one': '%d canción del archivo no está en este dispositivo.',
      'other': '%d canciones del archivo no están en este dispositivo.',
    },
    'search_songs_count': {'one': '%d canción', 'other': '%d canciones'},
    'search_albums_count': {'one': '%d álbum', 'other': '%d álbumes'},
    'playlist_count': {'one': '%d lista', 'other': '%d listas'},
    'folder_count': {'one': '%d carpeta', 'other': '%d carpetas'},
  },
  'fr': {
    'played_times': {'one': 'Lu %d fois', 'other': 'Lu %d fois'},
    'queue_count': {'one': '%d morceau dans la file', 'other': '%d morceaux dans la file'},
    'song_count': {'one': '%d morceau', 'other': '%d morceaux'},
    'search_section_songs': {'one': 'Morceau', 'other': 'Morceaux (%d)'},
    'search_section_albums': {'one': 'Album', 'other': 'Albums (%d)'},
    'search_section_artists': {'one': 'Artiste', 'other': 'Artistes (%d)'},
    'search_section_playlists': {'one': 'Playlist', 'other': 'Playlists (%d)'},
    'stats_play_count': {'one': '%d écoute', 'other': '%d écoutes'},
    'restore_missing': {
      'one': '%d morceau de la sauvegarde n\'est pas sur cet appareil.',
      'other': '%d morceaux de la sauvegarde ne sont pas sur cet appareil.',
    },
    'restore_lyrics': {
      'one': 'Paroles de %d morceau restaurées.',
      'other': 'Paroles de %d morceaux restaurées.',
    },
    'm3u_imported': {
      'one': '« %1\$s » créée avec %2\$d morceau.',
      'other': '« %1\$s » créée avec %2\$d morceaux.',
    },
    'm3u_missing': {
      'one': '%d morceau du fichier n\'est pas sur cet appareil.',
      'other': '%d morceaux du fichier ne sont pas sur cet appareil.',
    },
    'search_songs_count': {'one': '%d morceau', 'other': '%d morceaux'},
    'search_albums_count': {'one': '%d album', 'other': '%d albums'},
    'playlist_count': {'one': '%d playlist', 'other': '%d playlists'},
    'folder_count': {'one': '%d dossier', 'other': '%d dossiers'},
  },
  'ja': {
    'played_times': {'other': '%d回再生'},
    'queue_count': {'other': 'キュー内 %d 曲'},
    'song_count': {'other': '%d 曲'},
    'search_section_songs': {'other': '曲（%d）'},
    'search_section_albums': {'other': 'アルバム（%d）'},
    'search_section_artists': {'other': 'アーティスト（%d）'},
    'search_section_playlists': {'other': 'プレイリスト（%d）'},
    'stats_play_count': {'other': '%d回'},
    'restore_missing': {'other': 'バックアップの %d 曲はこの端末にありません。'},
    'restore_lyrics': {'other': '%d 曲の歌詞を復元しました。'},
    'm3u_imported': {'other': '「%1\$s」を %2\$d 曲で作成しました。'},
    'm3u_missing': {'other': 'ファイルの %d 曲はこの端末にありません。'},
    'search_songs_count': {'other': '%d 曲'},
    'search_albums_count': {'other': '%d 枚のアルバム'},
    'playlist_count': {'other': '%d 件のプレイリスト'},
    'folder_count': {'other': '%d 個のフォルダ'},
  },
  'zh': {
    'played_times': {'other': '播放 %d 次'},
    'queue_count': {'other': '队列中有 %d 首歌曲'},
    'song_count': {'other': '%d 首歌曲'},
    'search_section_songs': {'other': '歌曲（%d）'},
    'search_section_albums': {'other': '专辑（%d）'},
    'search_section_artists': {'other': '艺人（%d）'},
    'search_section_playlists': {'other': '播放列表（%d）'},
    'stats_play_count': {'other': '%d 次'},
    'restore_missing': {'other': '备份中有 %d 首歌曲不在此设备上。'},
    'restore_lyrics': {'other': '已恢复 %d 首歌曲的歌词。'},
    'm3u_imported': {'other': '已创建“%1\$s”，共 %2\$d 首歌曲。'},
    'm3u_missing': {'other': '文件中有 %d 首歌曲不在此设备上。'},
    'search_songs_count': {'other': '%d 首歌曲'},
    'search_albums_count': {'other': '%d 张专辑'},
    'playlist_count': {'other': '%d 个播放列表'},
    'folder_count': {'other': '%d 个文件夹'},
  },
};
