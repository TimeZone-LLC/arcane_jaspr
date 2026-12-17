part of 'grid.dart';

/// Submit the visible cells in row order without building rows of text.
extension AsciiCellRendering on AsciiGrid {
  /// Each nonblank cell supplies its column, row, UTF-16 code unit and ink.
  /// Read [AsciiGrid.text] after drawing to capture the same frame.
  void paintCells(
    AsciiEffect effect,
    double tick,
    void Function(int x, int y, int code, int ink) draw, {
    double density = 1,
    double? pointerX,
    double? pointerY,
    double pointerStrength = 1,
    bool protectCenter = false,
    AsciiSnapshot? previous,
    double progress = 1,
    AsciiGlyphs glyphs = AsciiGlyphs.original,
    AsciiInteraction interaction = AsciiInteraction.scene,
    double? motionPhase,
  }) {
    _prepare(
      effect,
      tick,
      density: density,
      pointerX: pointerX,
      pointerY: pointerY,
      pointerStrength: pointerStrength,
      protectCenter: protectCenter,
      previous: previous,
      progress: progress,
      glyphs: glyphs,
      interaction: interaction,
      motionPhase: motionPhase,
    );
    var i = 0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++, i++) {
        final code = _cells[i];
        if (code != 32) draw(x, y, code, _inks[i]);
      }
    }
  }
}
