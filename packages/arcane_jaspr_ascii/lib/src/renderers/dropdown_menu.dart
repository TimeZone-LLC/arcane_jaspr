import 'package:jaspr/jaspr.dart';
import 'package:arcane_jaspr/component/input/button.dart';
import 'package:arcane_jaspr_ascii/src/renderers/button.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/props/dropdown_menu_props.dart';
import 'package:arcane_jaspr/core/rendering/base/dropdown_menu_render_base.dart';

class AsciiDropdownMenu extends DropdownMenuRenderBase {
  const AsciiDropdownMenu(super.props, {super.key});

  @override
  Component buildTrigger(Map<String, String> triggerAttrs) {
    final button = props.trigger;
    if (button is! Button) return super.buildTrigger(triggerAttrs);
    return AsciiButton(
      button.props.copyWith(
        attributes: {...?button.attributes, ...triggerAttrs},
      ),
    );
  }

  @override
  String get rootClass => 'ascii-dropdown';

  @override
  String get triggerClass => 'ascii-dropdown-trigger';

  @override
  String get menuClass => 'ascii-dropdown-menu ascii-popover';

  @override
  String get itemClass => 'ascii-dropdown-item';

  @override
  String get submenuClass => 'ascii-dropdown-submenu ascii-popover';

  @override
  String get anchorOffset => '0';

  @override
  String get itemGap => '10px';

  @override
  String get itemPadding => '8px 12px';

  @override
  String get itemColor => 'var(--foreground)';

  @override
  String get itemBorderRadius => 'var(--radius)';

  @override
  String get transitionToken => '0s';

  @override
  String get shortcutLetterSpacing => '0';

  @override
  String get selectablePaddingLeft => '36px';

  @override
  String get indicatorLeft => '6px';

  @override
  String get indicatorColor => 'var(--foreground)';

  @override
  Map<String, String> menuStyles(DropdownMenuProps props) =>
      const <String, String>{};

  @override
  Map<String, String> get submenuMenuStyles => const <String, String>{};

  @override
  Component buildSeparator() =>
      const dom.div(classes: 'ascii-dropdown-divider', <Component>[]);

  @override
  Component buildLabel(String label) => dom.div(
    classes: 'ascii-dropdown-label',
    <Component>[Component.text(label)],
  );
}
