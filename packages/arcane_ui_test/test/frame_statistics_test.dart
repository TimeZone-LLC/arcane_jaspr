import 'package:arcane_ui_test/arcane_ui_test.dart';
import 'package:test/test.dart';

FrameSample frame(
  int n, {
  int? vsync,
  int build = 1000,
  int raster = 2000,
  int? total,
}) => (
  number: n,
  vsyncUs: vsync ?? n * 16000,
  buildUs: build,
  rasterUs: raster,
  totalUs: total ?? build + raster,
);

void main() {
  test('filter batched reports using the open and closed frame boundaries', () {
    final stats = frameStatistics(
      [
        frame(10, total: 99999),
        frame(15, total: 16667),
        frame(12, total: 17000),
        frame(16, total: 90000),
        frame(11, build: 19000),
        frame(13, raster: 18000),
      ],
      afterFrame: 10,
      throughFrame: 15,
      elapsedUs: 80000,
    );
    expect(stats, {
      'frames': 4,
      'elapsedUs': 80000,
      'intervalP95Us': 32000,
      'buildP95Us': 19000,
      'rasterP95Us': 18000,
      'p95Us': 21000,
      'overBudget': 3,
      'buildOverBudget': 1,
      'rasterOverBudget': 1,
    });
  });
  test('nearest-rank p95 excludes the slowest of twenty frames', () {
    final stats = frameStatistics(
      [for (var n = 1; n <= 20; n++) frame(n, total: 3000 + n)],
      afterFrame: 0,
      throughFrame: 20,
      elapsedUs: 320000,
    );
    expect(stats['p95Us'], 3019);
  });
  test('an empty window, duplicate report or backward clock is rejected', () {
    for (final sample in [
      <FrameSample>[],
      [frame(5)],
      [frame(2), frame(2)],
      [frame(1), frame(2, vsync: 0)],
    ]) {
      expect(
        () => frameStatistics(
          sample,
          afterFrame: 0,
          throughFrame: 4,
          elapsedUs: 50000,
        ),
        throwsStateError,
      );
    }
    expect(
      () => frameStatistics(
        [frame(1), frame(2)],
        afterFrame: -1,
        throughFrame: 2,
        elapsedUs: 50000,
      ),
      throwsStateError,
    );
  });
}
