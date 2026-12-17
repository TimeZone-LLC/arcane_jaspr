import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

enum CheckStyle {
  check,
  bullet,
  arrow,
  plus,
  star;

  ArcaneGlyph get glyph => switch (this) {
    check => ArcaneIcon.check(),
    bullet => ArcaneIcon.dot(),
    arrow => ArcaneIcon.arrowRight(),
    plus => ArcaneIcon.plus(),
    star => ArcaneIcon.star(),
  };
}

/// Decorative by default. A feature marker conveys availability even when
/// colors or a strikethrough cannot be seen.
class ListMarker extends Widget {
  final ArcaneGlyph glyph;
  final Color color;
  final double size;
  final String? label;
  final bool circular;
  const ListMarker({
    required this.glyph,
    required this.color,
    required this.size,
    this.label,
    this.circular = false,
    super.key,
  }) : assert(size > 0);
}

class ArcaneCheckItem extends StatelessWidget {
  final String text;
  final CheckStyle icon;
  final Color? iconColor, textColor;
  final double? fontSize, gap;

  const ArcaneCheckItem({
    required this.text,
    this.icon = CheckStyle.check,
    this.iconColor,
    this.textColor,
    this.fontSize,
    this.gap,
    super.key,
  }) : assert(fontSize == null || fontSize > 0),
       assert(gap == null || gap >= 0);

  @override
  Widget build(BuildContext context) {
    final palette = context.theme.colors;
    final size = fontSize ?? 14;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: gap ?? 8,
      children: [
        ListMarker(
          glyph: icon.glyph,
          color: iconColor ?? Color(palette.textInk(palette.accent)),
          size: size * 1.5,
        ),
        Flexible(
          child: Text(
            text,
            style: TextStyle(color: textColor, fontSize: size, height: 1.5),
          ),
        ),
      ],
    );
  }
}

/// An informational list. Its markers are not interactive checkboxes.
class ArcaneCheckList extends Widget {
  final List<String> items;
  final CheckStyle icon;
  final Color? iconColor, textColor;
  final double? fontSize, itemGap, listGap;
  final CrossAxisAlignment? alignItems;

  const ArcaneCheckList({
    required this.items,
    this.icon = CheckStyle.check,
    this.iconColor,
    this.textColor,
    this.fontSize,
    this.itemGap,
    this.listGap,
    this.alignItems,
    super.key,
  }) : assert(fontSize == null || fontSize > 0),
       assert(itemGap == null || itemGap >= 0),
       assert(listGap == null || listGap >= 0);

  Iterable<ArcaneCheckItem> get rows => items.map(
    (text) => ArcaneCheckItem(
      text: text,
      icon: icon,
      iconColor: iconColor,
      textColor: textColor,
      fontSize: fontSize,
      gap: itemGap,
    ),
  );
}

class ArcaneFeatureRow extends StatelessWidget {
  final String feature;
  final bool included, strikethrough, circularIcon;
  final Color? includedColor, excludedColor;
  final String? tooltip;
  final double? iconSize;

  const ArcaneFeatureRow({
    required this.feature,
    this.included = true,
    this.includedColor,
    this.excludedColor,
    this.strikethrough = true,
    this.circularIcon = true,
    this.tooltip,
    this.iconSize,
    super.key,
  }) : assert(iconSize == null || iconSize > 0);

  ArcaneFeatureRow copyWith({
    String? feature,
    bool? included,
    Color? includedColor,
    Color? excludedColor,
    bool? strikethrough,
    bool? circularIcon,
    String? tooltip,
    double? iconSize,
  }) => ArcaneFeatureRow(
    feature: feature ?? this.feature,
    included: included ?? this.included,
    includedColor: includedColor ?? this.includedColor,
    excludedColor: excludedColor ?? this.excludedColor,
    strikethrough: strikethrough ?? this.strikethrough,
    circularIcon: circularIcon ?? this.circularIcon,
    tooltip: tooltip ?? this.tooltip,
    iconSize: iconSize ?? this.iconSize,
    key: key,
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.theme.colors;
    final color = included
        ? includedColor ??
              Color(palette.textInk(palette.fill(ButtonVariant.success)))
        : excludedColor ?? Color(palette.muted);
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        ListMarker(
          glyph: included ? ArcaneIcon.check() : ArcaneIcon.x(),
          label: included ? 'Included' : 'Excluded',
          size: iconSize ?? 18,
          color: color,
          circular: circularIcon,
        ),
        Flexible(
          child: Text(
            feature,
            size: FontSize.sm,
            muted: !included,
            decoration: !included && strikethrough
                ? TextDecoration.lineThrough
                : null,
          ),
        ),
      ],
    );
    return tooltip == null || tooltip!.isEmpty
        ? row
        : ArcaneTooltip(text: tooltip, child: row);
  }
}
