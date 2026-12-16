import 'dart:io';

import 'package:audio_service_platform_interface/audio_service_platform_interface.dart';
import 'package:audio_service_win/audio_service_win.dart';
import 'package:bmusic/playback/media_browser.dart';
import 'package:bmusic/playback/media_session.dart';
import 'package:bmusic/utils/shortcuts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  test('Windows shows the song, and its buttons control the player', () async {
    const channel = MethodChannel('audio_service_win');
    final shown = <String, Map<Object?, Object?>>{};
    messenger.setMockMethodCallHandler(channel, (call) async {
      shown[call.method] = (call.arguments as Map<Object?, Object?>?) ?? const {};
      return null;
    });
    Future<void> press(String method, Object argument) async {
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method, argument)),
        (_) {},
      );
      await pumpEventQueue();
    }

    // audio_service keeps a picture cache, which needs a folder.
    final cache = Directory.systemTemp.createTempSync('bmusic_cache');
    addTearDown(() => cache.deleteSync(recursive: true));
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => cache.path,
    );

    AudioServicePlatform.instance = AudioServiceWin();
    final app = await TestApp.start([
      song(1, title: 'One', artist: 'Ann'),
      song(2, title: 'Two', artist: 'Bob'),
    ]);
    final player = app.player;
    await MediaSession.start(
      player,
      app.userData,
      MediaBrowser(app.services.library, app.userData, player),
      app.directory.path,
    );
    player.playSongs(app.services.library.songs);
    await pumpEventQueue();
    expect(shown['setMetadata'], containsPair('title', 'One'));
    expect(shown['setMetadata'], containsPair('artist', 'Ann'));
    expect(shown['setPlayback'], containsPair('canNext', true));

    await press('onButton', 'next');
    expect(player.current!.title, 'Two');
    expect(shown['setMetadata'], containsPair('title', 'Two'));
    await press('onButton', 'pause');
    expect(player.playing, false);
    expect(shown['setPlayback'], containsPair('status', 1));
    await press('onButton', 'play');
    expect(player.playing, true);
    await press('onSeek', 42000);
    expect(app.engine.position, const Duration(seconds: 42));

    await app.quit();
    app.deleteFiles();
  });

  test('media keys are left to the system when it controls the player', () {
    expect(shortcutFor(LogicalKeyboardKey.mediaPlayPause), ShortcutAction.playPause);
    expect(shortcutFor(LogicalKeyboardKey.mediaPlayPause, mediaKeys: false), null);
    expect(shortcutFor(LogicalKeyboardKey.space, mediaKeys: false), ShortcutAction.playPause);
  });
}
