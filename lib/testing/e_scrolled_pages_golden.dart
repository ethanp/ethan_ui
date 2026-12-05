import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

extension EScrolledPagesGolden on WidgetTester {
  /// Matches [boundary] against golden files, one per screenful of the page's
  /// first [Scrollable], scrolling down from the top and ending at the
  /// bottom. A screen that does not scroll gets a single `<prefix>.png`;
  /// otherwise the files are `<prefix>_page_1.png`, `<prefix>_page_2.png`, and
  /// so on. Leaves the scroll view at its last page.
  ///
  /// This is how a golden covers a tall card at the phone's real window
  /// height: every page is what the phone shows at that scroll position.
  Future<void> expectScrolledPagesMatchGoldens({
    required Finder boundary,
    required String goldenPathPrefix,
  }) async {
    final ScrollPosition scrollPosition = state<ScrollableState>(
      find.byType(Scrollable).first,
    ).position;
    final int pageCount =
        (scrollPosition.maxScrollExtent / scrollPosition.viewportDimension)
            .ceil() +
        1;
    for (var pageIndex = 0; pageIndex < pageCount; pageIndex++) {
      scrollPosition.jumpTo(
        math.min(
          pageIndex * scrollPosition.viewportDimension,
          scrollPosition.maxScrollExtent,
        ),
      );
      await pump();
      await expectLater(
        find.byKey(boundary.evaluate().first.widget.key!),
        matchesGoldenFile(
          pageCount == 1
              ? '$goldenPathPrefix.png'
              : '${goldenPathPrefix}_page_${pageIndex + 1}.png',
        ),
      );
    }
  }
}
