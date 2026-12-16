import 'package:jaspr/jaspr.dart';

import 'package:arcane_jaspr/core/props/scroll_rail_props.dart';
import 'package:arcane_jaspr/core/rendering/base/scroll_rail_render_base.dart';

class AsciiScrollRail extends ScrollRailRenderBase {
  const AsciiScrollRail(super.props, {super.key});

  @override
  String get railClass => 'ascii-scroll-rail';

  @override
  String get idPrefix => 'ascii-scroll-rail-';

  @override
  String get defaultBackground => 'transparent';

  @override
  String borderStyle(bool showBorder) => 'none';

  @override
  String get scrollbarColor => 'auto';
}

class AsciiScrollRailLayout extends ScrollRailLayoutRenderBase {
  const AsciiScrollRailLayout(super.props, {super.key});

  @override
  String get layoutClass => 'ascii-scroll-rail-layout';

  @override
  String get contentClass => 'ascii-scroll-rail-content';

  @override
  String get mainRailPersistenceId => 'ascii-main-rail';

  @override
  String get defaultContentBackground => 'transparent';

  @override
  Component buildRail(ScrollRailProps railProps) => AsciiScrollRail(railProps);
}
