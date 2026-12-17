/// Frame identifiers come from the host engine, which can deliver several
/// exercises together in one batch. Durations and timestamps use microseconds.
typedef FrameSample = ({
  int number,
  int vsyncUs,
  int buildUs,
  int rasterUs,
  int totalUs,
});

/// Measure only frames begun during an exercise, including late reports.
/// The engine's frame numbers can skip values and need not start at zero.
Map<String, int> frameStatistics(
  Iterable<FrameSample> reports, {
  required int afterFrame,
  required int throughFrame,
  required int elapsedUs,
}) {
  if (afterFrame < 0 || throughFrame <= afterFrame || elapsedUs <= 0) {
    throw StateError('Missing frame boundary or elapsed time');
  }
  final frames =
      reports
          .where((f) => f.number > afterFrame && f.number <= throughFrame)
          .toList()
        ..sort((a, b) => a.number.compareTo(b.number));
  if (frames.length < 2) throw StateError('Insufficient frame reports');
  final gaps = <int>[];
  for (var i = 1; i < frames.length; i++) {
    final gap = frames[i].vsyncUs - frames[i - 1].vsyncUs;
    if (gap < 0 || frames[i].number == frames[i - 1].number) {
      throw StateError('Inconsistent frame sequence');
    }
    gaps.add(gap);
  }

  int p95(Iterable<int> samples) {
    final values = samples.toList()..sort();
    return values[(values.length * 95 + 99) ~/ 100 - 1];
  }

  const budget = 16667;
  return {
    'frames': frames.length,
    'elapsedUs': elapsedUs,
    'intervalP95Us': p95(gaps),
    'buildP95Us': p95(frames.map((f) => f.buildUs)),
    'rasterP95Us': p95(frames.map((f) => f.rasterUs)),
    'p95Us': p95(frames.map((f) => f.totalUs)),
    'overBudget': frames.where((f) => f.totalUs > budget).length,
    'buildOverBudget': frames.where((f) => f.buildUs > budget).length,
    'rasterOverBudget': frames.where((f) => f.rasterUs > budget).length,
  };
}
