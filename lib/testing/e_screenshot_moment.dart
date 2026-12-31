import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta/meta.dart';

/// The moment every committed screenshot is drawn at: a Wednesday afternoon.
/// A picture's fixtures date themselves from this, never from the real time,
/// so drawing it again gives the same pixels.
final DateTime screenshotMoment = DateTime(2026, 3, 18, 14);

/// [testWidgets] for a test whose screen says what time it is: `clock.now()`
/// starts at [screenshotMoment] and advances with the frames the test pumps.
///
/// Code under test has to read `clock.now()`; `DateTime.now()` cannot be faked.
/// Fixtures declared in `main()` are built outside this clock, so they date
/// themselves from [screenshotMoment].
@isTest
void testWidgetsAtScreenshotMoment(
  String description,
  WidgetTesterCallback body, {
  bool? skip,
  TestVariant<Object?> variant = const DefaultTestVariant(),
  dynamic tags,
}) => testWidgets(
  description,
  (tester) {
    final Clock pumpedClock = clock;
    final DateTime pumpedFrom = pumpedClock.now();
    return withClock(
      Clock(
        () => screenshotMoment.add(pumpedClock.now().difference(pumpedFrom)),
      ),
      () => body(tester),
    );
  },
  skip: skip,
  variant: variant,
  tags: tags,
);
