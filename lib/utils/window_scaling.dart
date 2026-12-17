import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// How much to enlarge the app in a window of [size], in logical pixels.
///
/// Layouts stop growing at some point, so a much larger window (a 4K monitor
/// with little Windows scaling) would be half empty, with small text. From
/// about 1920 × 1000 up, everything grows with the window instead.
double windowScale(Size size) => math.min(size.width / 1920, size.height / 1000).clamp(1.0, 3.0);

/// A binding that applies [windowScale] to the whole app.
///
/// It is done here, and not with a Transform around the app, because Flutter
/// places dragged list items and the menus of text fields wrongly inside one.
/// Goes together with [WindowScaledMediaQuery].
class WindowScalingBinding extends WidgetsFlutterBinding with WindowScaling {
  static WidgetsBinding? _instance;

  static WidgetsBinding ensureInitialized() => _instance ??= WindowScalingBinding();
}

mixin WindowScaling on WidgetsBinding {
  final _waiting = Queue<PointerEvent>();

  static double _scaleOf(ui.FlutterView view) =>
      windowScale(view.physicalSize / view.devicePixelRatio);

  @override
  void initInstances() {
    super.initInstances();
    platformDispatcher.onPointerDataPacket = _onPointerDataPacket;
  }

  @override
  ViewConfiguration createViewConfigurationFor(RenderView renderView) {
    final view = renderView.flutterView;
    final ratio = view.devicePixelRatio * _scaleOf(view);
    final physical = BoxConstraints.fromViewConstraints(view.physicalConstraints);
    return ViewConfiguration(
      physicalConstraints: physical,
      logicalConstraints: physical / ratio,
      devicePixelRatio: ratio,
    );
  }

  /// What GestureBinding does, with the scaled pixel ratio.
  void _onPointerDataPacket(ui.PointerDataPacket packet) {
    _waiting.addAll(
      PointerEventConverter.expand(packet.data, (viewId) {
        final view = platformDispatcher.view(id: viewId);
        return view == null ? null : view.devicePixelRatio * _scaleOf(view);
      }),
    );
    if (!locked) _dispatchWaiting();
  }

  @override
  void unlocked() {
    super.unlocked();
    _dispatchWaiting();
  }

  void _dispatchWaiting() {
    while (_waiting.isNotEmpty) {
      handlePointerEvent(_waiting.removeFirst());
    }
  }
}

/// Tells the app about the size and pixel ratio that it gets from [WindowScaling].
/// Goes around the MaterialApp.
class WindowScaledMediaQuery extends StatelessWidget {
  final Widget child;

  const WindowScaledMediaQuery({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final window = MediaQuery.of(context);
    final scale = windowScale(window.size);
    return MediaQuery(
      data: window.copyWith(
        size: window.size / scale,
        devicePixelRatio: window.devicePixelRatio * scale,
        padding: window.padding / scale,
        viewPadding: window.viewPadding / scale,
        viewInsets: window.viewInsets / scale,
        systemGestureInsets: window.systemGestureInsets / scale,
      ),
      child: child,
    );
  }
}
