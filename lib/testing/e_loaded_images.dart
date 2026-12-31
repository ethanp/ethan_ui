import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

extension ELoadedImages on WidgetTester {
  /// Loads and draws every picture now on screen ([Image]s and box
  /// decoration images). Use it instead of awaiting `precacheImage`.
  ///
  /// A widget test runs on a fake clock: reading a file or decoding a picture
  /// only finishes while [runAsync] lets real time pass, and what it then
  /// calls back only runs on a [pump]. Awaiting `precacheImage` on either side
  /// alone never returns, so this alternates the two. Throws after [limit] of
  /// real time, naming the pictures still loading.
  Future<void> loadImages({
    Duration limit = const Duration(seconds: 10),
  }) async {
    final stillLoading = <ImageProvider>{};
    void load(ImageProvider picture, Element element) {
      if (!stillLoading.add(picture)) return;
      // A picture that fails is reported by the test binding, and counts as
      // finished here.
      precacheImage(
        picture,
        element,
      ).whenComplete(() => stillLoading.remove(picture));
    }

    for (final element in find.byType(Image).evaluate()) {
      load((element.widget as Image).image, element);
    }
    for (final element in find.byType(DecoratedBox).evaluate()) {
      final Decoration decoration = (element.widget as DecoratedBox).decoration;
      if (decoration is BoxDecoration && decoration.image != null) {
        load(decoration.image!.image, element);
      }
    }
    if (stillLoading.isEmpty) return;

    final waited = Stopwatch()..start();
    while (stillLoading.isNotEmpty) {
      if (waited.elapsed > limit) {
        throw StateError('Pictures never finished loading: $stillLoading');
      }
      await runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await pump();
    }
    await pump();
  }
}
