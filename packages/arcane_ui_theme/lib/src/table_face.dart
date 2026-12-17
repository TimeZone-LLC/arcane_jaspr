part of '../arcane_ui_theme.dart';

/// Minimum row heights and horizontal insets for the documentation styles.
/// Both hosts allow the rows to grow when content wraps or text is scaled.
class TableFace {
  final double columnWidth, headerHeight, rowHeight, inset;
  final int headerWeight;
  final double headerSize;
  const TableFace(
    this.columnWidth,
    this.headerHeight,
    this.rowHeight,
    this.inset,
    this.headerSize,
    this.headerWeight,
  );

  static TableFace? resolve(ArcaneTheme theme, {bool data = false}) =>
      switch (theme.controls?.buttonStyle) {
        ButtonStyleId.ascii => TableFace(96, 55, data ? 54 : 58, 12, 16, 700),
        ButtonStyleId.neon => TableFace(88, 26, data ? 54 : 58, 10, 16, 700),
        ButtonStyleId.win95 => const TableFace(66, 30, 31, 6, 16, 700),
        ButtonStyleId.minimalism => const TableFace(128, 40, 39, 8, 11, 500),
        ButtonStyleId.shadcn => const TableFace(128, 40, 39, 8, 14, 500),
        ButtonStyleId.neucomic => const TableFace(70, 47, 51, 8, 12.8, 700),
        ButtonStyleId.neubrutalism => TableFace(
          92,
          data ? 52 : 56,
          data ? 54 : 58,
          12,
          13,
          700,
        ),
        null => null,
      };
}
