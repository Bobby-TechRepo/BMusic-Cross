import 'dart:ui' as ui;

import 'package:bmusic/utils/window_scaling.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Binding extends AutomatedTestWidgetsFlutterBinding with WindowScaling {}

void main() {
  final binding = _Binding();

  test('only windows larger than a Full HD screen are enlarged', () {
    expect(windowScale(const Size(390, 844)), 1);
    expect(windowScale(const Size(1440, 900)), 1);
    expect(windowScale(const Size(1920, 1080)), 1);
    expect(windowScale(const Size(3440, 900)), 1); // Wide but not tall.
    expect(windowScale(const Size(1200, 1900)), 1); // Tall but not wide.
    expect(windowScale(const Size(2560, 1440)), closeTo(1.333, 0.001)); // 4K at 150%
    expect(windowScale(const Size(3840, 2160)), 2); // 4K at 100%
    expect(windowScale(const Size(15360, 8640)), 3);
  });

  testWidgets('a 4K window is laid out at half size, and the mouse follows', (tester) async {
    addTearDown(tester.view.reset);
    tester.view
      ..physicalSize = const Size(3840, 2160)
      ..devicePixelRatio = 1;

    late MediaQueryData media;
    Offset? tapped;
    await tester.pumpWidget(
      WindowScaledMediaQuery(
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              media = MediaQuery.of(context);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => tapped = details.globalPosition,
                child: const SizedBox.expand(),
              );
            },
          ),
        ),
      ),
    );
    expect(media.size, const Size(1920, 1080));
    expect(media.devicePixelRatio, 2);
    expect(tester.getSize(find.byType(MaterialApp)), const Size(1920, 1080));

    // As the system reports it: in physical pixels.
    ui.PointerData at(ui.PointerChange change, {int buttons = 0}) => ui.PointerData(
      viewId: tester.view.viewId,
      change: change,
      kind: ui.PointerDeviceKind.mouse,
      buttons: buttons,
      physicalX: 3000,
      physicalY: 1000,
    );
    binding.platformDispatcher.onPointerDataPacket!(
      ui.PointerDataPacket(
        data: [
          at(ui.PointerChange.add),
          at(ui.PointerChange.down, buttons: 1),
          at(ui.PointerChange.up),
          at(ui.PointerChange.remove),
        ],
      ),
    );
    await tester.pump();
    expect(tapped, const Offset(1500, 500));
  });
}
