import 'package:bmusic/l10n/l10n.dart';
import 'package:bmusic/main.dart';
import 'package:bmusic/ui/components/mini_player.dart';
import 'package:bmusic/ui/components/rotary_knob.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  final songs = [
    for (var i = 1; i <= 6; i++)
      song(i, title: 'Track $i', artist: 'Artist ${i.isEven}', album: 'Album ${i % 3}'),
  ];
  late TestApp app;

  Future<void> open(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    app = (await tester.runAsync(() => TestApp.start(songs, inMemory: true)))!;
    app.services.settings.language = 'en';
    await tester.pumpWidget(BMusicApp(services: app.services));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    app.player.pause();
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(app.quit);
    app.deleteFiles();
  }

  for (final (name, size) in [
    ('phone', const Size(400, 850)),
    ('small window', const Size(700, 700)),
    ('desktop', const Size(1280, 800)),
    ('short window', const Size(900, 480)),
  ]) {
    testWidgets('every tab opens and a song plays: $name', (tester) async {
      await open(tester, size);
      for (final tab in ['Albums', 'Artists', 'Folders', 'Playlists', 'Songs']) {
        await tester.ensureVisible(find.text(tab).last);
        await tester.pump();
        await tester.tap(find.text(tab).last);
        await settle(tester);
      }
      await tester.tap(find.text('Track 1').first);
      await settle(tester);
      expect(app.engine.loaded!.title, 'Track 1');
      expect(app.player.playing, true);
      expect(find.byType(MiniPlayer), size.width < 840 ? findsOneWidget : findsNothing);
      await close(tester);
    });
  }

  for (final (name, size) in [
    ('phone', const Size(400, 850)),
    ('desktop', const Size(1280, 800)),
  ]) {
    testWidgets('equalizer, lyrics, statistics, tags and settings: $name', (tester) async {
      await open(tester, size);
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await settle(tester);
        expect(tester.takeException(), null);
      }

      final l10n = L10n.of(tester.element(find.byType(Navigator).last));
      await tap(find.text('Songs').last);
      await tap(find.text('Track 1').first);
      final phone = size.width < 840;
      await tap(phone ? find.byType(MiniPlayer) : find.byTooltip(l10n.cdQueuePanel));
      await tap(find.text(l10n.lyrics).last);
      await tap(find.text(l10n.equalizer).last);
      await tap(find.byType(Switch));
      expect(app.services.sound.enabled, true);
      await tap(find.text('Rock'));
      expect(app.engine.sound.levels, [500, 300, -100, 300, 500]);
      final knob = find.byType(RotaryKnob).first;
      await tester.ensureVisible(knob);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);

      await tap(find.byTooltip(l10n.statsTitle).last);
      await tap(find.text(l10n.statsPeriodAll));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      await close(tester);
    });
  }

  testWidgets('every language shows its own tab names', (tester) async {
    await open(tester, const Size(400, 850));
    final seen = <String>{};
    for (final code in L10n.supportedLanguages) {
      app.services.settings.language = code;
      await settle(tester);
      seen.add(L10n.of(tester.element(find.byType(Navigator).last)).back);
      expect(tester.takeException(), null);
    }
    expect(seen, hasLength(L10n.supportedLanguages.length));
    await close(tester);
  });
}

/// Animations such as the spinning record never end, so pumpAndSettle would not return.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
