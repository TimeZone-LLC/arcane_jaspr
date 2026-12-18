import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/card_face.dart';

/// Splitter visuals are narrower than the accessible pointer target.
class ResizeFace extends CardFace {
  const ResizeFace(super.style, super.colors);

  static ResizeFace? resolve(ArcaneTheme theme) {
    final style = theme.controls?.buttonStyle;
    final palette = theme.colors.roles;
    return style == null || palette == null ? null : ResizeFace(style, palette);
  }

  BoxShadow? get panelShadow => brutal ? shadows.single : null;
  double get frame => brutal
      ? 3
      : comic
      ? 2
      : 0;
  double get breadth => bold ? 14 : 12;
  double get length => bold
      ? 24
      : simple
      ? 16
      : 18;
  double get stroke => brutal
      ? 4
      : comic
      ? 2
      : ascii
      ? 0
      : 1;
  double get corner => style == ButtonStyleId.shadcn
      ? 4
      : neon || comic
      ? 2
      : 0;
  double get spacing => simple ? 1 : 2;
  int get outline => classic && dark ? 0xff4a4a4a : edge;
  int track(bool showGrip) => simple || bold || !showGrip && ascii ? edge : 0;

  /// A styled sidebar or split view measures its sized pane against the
  /// whole frame. Its unbounded sibling absorbs the divider width.
  int? sizedPane(ArcaneResizable config) {
    final panels = config.panels;
    if (panels.length != 2) return null;
    final index = panels.first.defaultSize != null ? 0 : 1;
    final other = panels[1 - index];
    if (panels[index].defaultSize == null ||
        other.defaultSize != null ||
        other.minimum != 0 ||
        other.maximum != 100) {
      return null;
    }
    return index;
  }

  double get leadingEdge => brutal
      ? 2
      : comic || neon || classic
      ? 1
      : 0;

  // Keep the full pointer target inside the layout when an end panel closes.
  static double alignment(ResizableLayout layout, int index) {
    if (index == 0 && layout.sizes.first == 0) return -1;
    if (index == layout.sizes.length - 2 && layout.sizes.last == 0) return 1;
    return 0;
  }

  int get fill => simple
      ? edge
      : neon
      ? (dark ? 0xff181818 : 0xffd4e3dd)
      : classic && dark
      ? 0xff2a2a2a
      : colors.card;
  int get dot => ascii
      ? colors.primary
      : bold
      ? edge
      : classic
      ? (dark ? 0xffbcbcbc : 0xff404040)
      : colors.mutedForeground;
  double width(ArcaneResizable config) =>
      math.max(config.handleSize, config.showGrip ? breadth + leadingEdge : 0);
}
