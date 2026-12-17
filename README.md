<p align="center">
  <img src="docs/icon.png" width="112" alt="BMusic icon" />
</p>

# BMusic

BMusic is an offline music player for Android, Windows and macOS, written in Dart with Flutter.
It plays the music already on your device, with a phone layout and a separate layout for desktop
windows and tablets. It has no ads and no account, and it never goes online.

This is the Flutter version of the
[original Android app](https://github.com/Bobby-TechRepo/BMusic), which is written in Kotlin with
Jetpack Compose.

<p align="center">
  <img src="docs/screenshots/phone_playlists.png" width="230" alt="Phone layout, Playlists tab, light theme" />
  &nbsp;
  <img src="docs/screenshots/phone_dark.png" width="230" alt="Songs tab in the dark theme" />
  &nbsp;
  <img src="docs/screenshots/phone_playing.png" width="230" alt="Now playing screen" />
</p>

<p align="center">
  <img src="docs/screenshots/desktop.png" width="720" alt="Desktop layout: navigation rail, library section and player" />
</p>

<p align="center">
  <img src="docs/screenshots/desktop_lyrics.png" width="720" alt="Desktop layout with synced lyrics open in the side panel" />
</p>

## Features

### Library
- **Where the music comes from:**
  - **Android:** the phone's own music library (MediaStore).
  - **Windows and macOS:** your Music folder, plus any folders you add under
    *Settings › Music folders*. Subfolders are included, and changes are picked up while the app
    is open.
- **Five tabs:** Playlists, Songs, Albums, Artists and Folders.
- **Built-in playlists:** Favourites, Recently added, Most played and Recently played.
- **Smart playlists:** Rediscover (songs you loved but haven't played in a month) and Never played.
- **Custom playlists:** create, rename, reorder by drag, add songs, multi-select, and import
  from **M3U** files.
- **Song sorting:** by title, artist, album, recently added or length. The choice is remembered.
- **Folders tab:** browse by folder and play a whole folder.
- **Global search:** finds songs, albums, artists and playlists, with filter chips,
  highlighted matches and recent searches.
- **One song menu everywhere:** play next, add to queue, favourite, add to playlist, go to album
  or artist, and edit tags. Android can also share the audio file; desktop can show it in its
  folder.
- **Tag editor:** writes title, artist, album, cover and other tags back into MP3, FLAC, Ogg, Opus,
  M4A and WAV files.

### Playback
- **System controls:** the Android notification, lock screen and headset buttons, the Windows
  media controls, and Now Playing on macOS. The Android notification adds Favourite and Shuffle
  buttons.
- **Queue:** reorder by the drag handle, remove songs, clear the queue, or save it as a playlist.
- **Shuffle and repeat** without stutter. The queue and position are restored after a restart.
- **Song transitions:** Off, Fade or a true Crossfade, with an option to keep albums gapless.
- **Gapless playback** and a playback speed setting.
- **Sleep timer:** a number of minutes or "end of song", with a gentle fade-out.
- **Volume levelling (ReplayGain):** per song or per album.
- **Equalizer** with presets and custom bands, plus Bass boost and Loudness boost on rotary
  knobs. Android phones that support it also get Surround.
- **Lyrics:** synced or plain. They come from imported `.lrc` files, a `.lrc` file beside the song
  (desktop), or the file's own tags.

### Everywhere else
- **Listening stats:** total time, plays, top songs, top artists and an activity chart (7 days,
  30 days or all time).
- **Backup and restore:** playlists, favourites, stats and imported lyrics, saved to a JSON file
  you choose. Backups from the original Android app can be restored here.
- **Appearance:** light and dark themes that follow the system, and an accent colour.
- **Five languages:** English, Spanish, French, Japanese and Chinese, switchable inside the app.
- **Wide windows and tablets:** from 840 px wide, a navigation rail, the library and the player sit
  side by side. Queue, Lyrics and Equalizer open in a slide-over panel.
- **Large monitors:** above about 1920 × 1000, the whole app grows with the window, so it fills a 4K
  screen at any Windows scaling.
- **Accessibility:** screen reader labels, and reduced motion.
- **Keyboard shortcuts:** play/pause, next, previous, seek and search. *Settings › Keyboard
  shortcuts* lists them.
- **Private crash reports:** the last crash is stored on the device and only leaves it if you share
  or copy it.

### Only on Android
- **Home-screen widget:** a "Now playing" widget with artwork and controls.
- **Android Auto and Assistant:** browse Songs, Albums, Artists and Playlists, and search by voice.
- **Open with BMusic:** play a music file straight from a file manager, a download or a chat app.
- **Shake to change song:** an optional setting that skips to the next song.
- **Match wallpaper:** theme colours from the wallpaper (Material You, Android 12+).

## Architecture

```
Flutter UI (screens, pages, components)
        │  calls ↓            ↑ listens (ChangeNotifier)
PlayerController · MusicLibrary · UserData · AppSettings · SoundSettings
        │
        ├── LibrarySource ── MediaStore (Android) or a folder scanner (desktop)
        ├── AudioEngine ──── ExoPlayer (Android) or libmpv (desktop)
        ├── SQLite ───────── playlists, favourites, play counts, listening history
        └── JSON files ───── settings, equalizer, queue and position, library index
```

- **Services:** `AppServices` creates everything once at start, and `AppScope` hands it to the
  screens. There is no state management package.
- **Playback:** `PlayerController` is what every screen, the notification and the keyboard talk to.
  It owns the queue and tells an `AudioEngine` which song to play and which one follows.
  - `JustAudioEngine` plays on Android and `MediaKitEngine` on desktop.
  - `TransitionEngine` wraps two of them, like the two decks of a DJ, for crossfades.
  - `MediaSession` connects the player to the system's media controls.
- **Library on desktop:** tags are cached in `library_index.json`, so only new or changed files are
  read again.
- **Tag editing:** a change is written to a copy, read back to check it, and only then takes the
  place of the original.
- **Equalizer:** Android uses the phone's own sound effects. Desktop uses libmpv's equalizer. The
  libmpv that ships with media_kit has no surround filter, so that knob is only on Android.
- **Android extras** are a plugin inside this project (`packages/bmusic_android`), so they also
  work when Android Auto or the widget starts the app without a screen.

### Folders

| Path | What it holds |
|---|---|
| `lib/data` | Library, playlists, statistics, tags, lyrics, backup, settings and M3U |
| `lib/playback` | Queue, player, sound settings, crossfade, sleep timer and the audio engines |
| `lib/platform` | Calls into Android and macOS code, and crash reports |
| `lib/ui` | `app_shell.dart` (navigation and layouts), plus `screens/`, `pages/`, `components/` and `theme/` |
| `lib/l10n` | Texts in five languages |
| `packages/bmusic_android` | Native Android code: MediaStore, sound effects, widget, shake and opened files |
| `test/` | Unit and widget tests |
| `docs/` | Icon and screenshots for this page |

### Main libraries

| Library | Used for |
|---|---|
| [just_audio](https://pub.dev/packages/just_audio) | Playback on Android (ExoPlayer) |
| [media_kit](https://pub.dev/packages/media_kit) | Playback on Windows and macOS (libmpv) |
| [audio_service](https://pub.dev/packages/audio_service), [audio_service_win](https://pub.dev/packages/audio_service_win) | Background playback and the system's media controls |
| [sqflite](https://pub.dev/packages/sqflite), [sqflite_common_ffi](https://pub.dev/packages/sqflite_common_ffi) | The SQLite database |
| [file_picker](https://pub.dev/packages/file_picker) | Choosing folders, lyrics, covers and backups |
| [flutter_svg](https://pub.dev/packages/flutter_svg) | Icons |

## Getting started

### Requirements
- **Flutter** with **Dart 3.14.3** or newer.
- **For Windows:** Visual Studio with *Desktop development with C++*, and Windows Developer Mode
  switched on (plugins use symlinks). The first build downloads libmpv, so it needs the internet.
- **For macOS:** macOS 12 or newer, with Xcode and CocoaPods.
- **For Android:** the Android SDK, and a phone, tablet or emulator running **Android 8.0 (API 26)**
  or newer with some music on it.

### Run it

```bash
flutter pub get

flutter run -d windows     # or: -d macos, or the ID of an Android device
flutter devices            # lists what you can run on

flutter test               # unit and widget tests
flutter analyze
```

On Android, allow access to music and notifications on the first launch.

### Release builds

Pushing a version tag to GitHub builds everything and publishes it as a GitHub release
(`.github/workflows/release.yml`):

```bash
git tag v1.0.0
git push origin v1.0.0
```

| File | For |
|---|---|
| `bmusic.apk` | Android |
| `bmusic-windows-setup.exe` | Windows installer |
| `bmusic-windows.zip` | Windows without installing: unpack it and run `bmusic.exe` |
| `bmusic-linux.tar.gz` | Linux x64. Needs libmpv (`sudo apt install libmpv2`) |

The version comes from the tag. To try the builds without publishing, use *Actions › BMusic Build
and Release › Run workflow*. macOS is not part of the workflow: run `flutter build macos` on a Mac.

#### Android signing key

1. Create a key once, and keep the file and its password somewhere safe. Without them you cannot
   update an app that people have already installed.
   ```bash
   keytool -genkeypair -v -keystore upload-keystore.jks -storetype PKCS12 -alias upload -keyalg RSA -keysize 2048 -validity 10000
   ```
2. **On your computer:** put the file in `android/app`, copy `android/key.properties.example` to
   `android/key.properties`, and fill it in. Git ignores both files. Then run
   `flutter build apk` or `flutter build appbundle`.
3. **On GitHub:** add these under *Settings › Secrets and variables › Actions*.

   | Secret | Value |
   |---|---|
   | `ANDROID_KEYSTORE_BASE64` | The key file as base64 text (see below) |
   | `ANDROID_KEYSTORE_PASSWORD` | The password |
   | `ANDROID_KEY_ALIAS` | `upload` |
   | `ANDROID_KEY_PASSWORD` | The same password |

   This PowerShell command copies the key file as base64 text:
   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\android\app\upload-keystore.jks")) | Set-Clipboard
   ```

Without a key, release builds on your computer are signed with the debug key, and the GitHub
workflow stops with an error.

#### Windows installer on your own PC

Install [Inno Setup 6](https://jrsoftware.org/isdl.php), then:

```powershell
flutter build windows --release
powershell -ExecutionPolicy Bypass -File windows\installer\package.ps1 -Version 1.0.0
```

The installer and the ZIP are written to `dist`. The installer is not code-signed, so Windows
SmartScreen may warn about it.

## Privacy

BMusic has no internet permission on Android and collects no data. Your library, statistics and
crash reports stay on your device.
