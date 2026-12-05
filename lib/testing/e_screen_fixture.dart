import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A screen as a widget test sees it: window size, pixel density, platform,
/// and the system text size. Golden tests tuned against a real device use
/// [ethansIphone], so every app is checked at the same size and layouts that
/// fit on the phone are not judged at a default text size the phone never
/// uses. Every test sets its screen the same way, through [apply].
class const EScreenFixture({
  required final String name,
  required final Size logicalSize,
  required final double pixelRatio,
  required final TargetPlatform platform,
  required final double textScale,
}) {
  /// Ethan's phone: an iPhone 14 Pro Max with Dynamic Type at XXL (iOS draws
  /// body text at 21pt against its default 17pt). Always its real 430x932
  /// window: a tall screen scrolls, as it does on the phone.
  static const ethansIphone = EScreenFixture(
    name: 'iPhone 14 Pro Max, Dynamic Type XXL',
    logicalSize: Size(430, 932),
    pixelRatio: 3,
    platform: TargetPlatform.iOS,
    textScale: 21 / 17,
  );

  /// A macOS window at the system's default text size. Unlike the phone its
  /// size is the test's choice: [width] stands in for a monitor fraction and
  /// [height] for how much of the screen the test needs to see.
  factory macWindow({
    required double width,
    required double height,
    double pixelRatio = 1,
    double textScale = 1,
  }) => EScreenFixture(
    name: 'macOS window ${width.round()}x${height.round()}',
    logicalSize: Size(width, height),
    pixelRatio: pixelRatio,
    platform: TargetPlatform.macOS,
    textScale: textScale,
  );

  /// Sizes the test window like this screen, makes the app see its platform
  /// and text size, and undoes all three when the test ends.
  void apply(WidgetTester tester) {
    debugDefaultTargetPlatformOverride = platform;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.devicePixelRatio = pixelRatio;
    tester.view.physicalSize = logicalSize * pixelRatio;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
}
