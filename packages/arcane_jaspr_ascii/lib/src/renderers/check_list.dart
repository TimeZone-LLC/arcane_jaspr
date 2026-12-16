import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/props/check_list_props.dart';
import 'package:arcane_jaspr/core/rendering/base/check_list_render_base.dart';

class AsciiCheckItem extends CheckItemRenderBase {
  const AsciiCheckItem(super.props, {super.key});

  @override
  String get themePrefix => 'ascii';

  @override
  String get defaultIconColor => 'currentColor';
}

class AsciiCheckList extends CheckListRenderBase {
  const AsciiCheckList(super.props, {super.key});

  @override
  String get themePrefix => 'ascii';

  @override
  Component buildCheckItem(CheckItemProps itemProps) =>
      AsciiCheckItem(itemProps);
}

class AsciiFeatureRow extends FeatureRowRenderBase {
  const AsciiFeatureRow(super.props, {super.key});

  @override
  String get themePrefix => 'ascii';

  @override
  String get defaultIncludedColor => 'currentColor';

  @override
  Component buildCircularIcon(
    Component iconWidget,
    String iconColor,
    String iconSize,
  ) => dom.div(
    classes: 'ascii-feature-row-icon',
    styles: dom.Styles(
      raw: <String, String>{
        'display': 'flex',
        'align-items': 'center',
        'justify-content': 'center',
        'width': iconSize,
        'height': iconSize,
        'border-radius': '50%',
        'flex-shrink': '0',
        'color': iconColor,
      },
    ),
    <Component>[iconWidget],
  );
}
