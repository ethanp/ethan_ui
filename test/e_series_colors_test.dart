import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('series colors are distinct and repeat past the last', () {
    expect(
      EChartSeriesColors.all.toSet(),
      hasLength(EChartSeriesColors.all.length),
    );
    expect(
      EChartSeriesColors.at(EChartSeriesColors.all.length),
      EChartSeriesColors.at(0),
    );
  });

  test('reserved colors are never handed out', () {
    final handedOut = [
      for (var index = 0; index < 20; index++)
        EChartSeriesColors.at(index, reserved: [EColors.warning, EColors.mono]),
    ];

    expect(handedOut, isNot(contains(EColors.warning)));
    expect(handedOut, isNot(contains(EColors.mono)));
  });
}
