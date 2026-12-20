import 'package:arcane_ui/arcane_ui.dart';

/// Surface metrics for elevated cards in the original stylesheet families.
/// Explicitly decorated cards and the other variants retain their settings.
class CardFace {
  final ButtonStyleId style;
  final ThemePalette colors;
  final bool alignedPanel;
  const CardFace(this.style, this.colors, {this.alignedPanel = false});

  static CardFace? resolve(ArcaneTheme theme, Card card) {
    final style = theme.controls?.buttonStyle;
    final colors = theme.colors.roles;
    if (style == null ||
        colors == null ||
        !card.castsShadow ||
        !card.border ||
        card.borderColor != null ||
        card.backgroundColor != null ||
        card.borderRadius != null) {
      return null;
    }
    // Full-width cards with an explicit alignment use the decorated panel
    // surface in NeuComic, including cards fitted to an aspect ratio.
    return CardFace(
      style,
      colors,
      alignedPanel: card.fillWidth && card.child is Align,
    );
  }

  bool get ascii => style == ButtonStyleId.ascii;
  bool get classic => style == ButtonStyleId.win95;
  bool get neon => style == ButtonStyleId.neon;
  bool get simple => style == ButtonStyleId.shadcn || minimal;
  bool get minimal => style == ButtonStyleId.minimalism;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get bold => comic || brutal;
  bool get dark => colors.isDark;
  int get background =>
      comic && !alignedPanel && !dark ? 0xfffcfbf8 : colors.card;
  int get edge => comic
      ? (dark ? 0xff111315 : 0xff171717)
      : brutal
      ? (dark ? 0xff080808 : 0xff000000)
      : ascii
      ? (dark ? 0xff358492 : 0xff6da8b1)
      : colors.border;
  double get padding => switch (style) {
    ButtonStyleId.ascii => 25.6,
    ButtonStyleId.neon => 20,
    ButtonStyleId.win95 => 16,
    ButtonStyleId.neubrutalism || ButtonStyleId.neucomic => 32,
    _ => 24,
  };
  double get border => classic || ascii
      ? 0
      : brutal || (comic && !alignedPanel)
      ? 3
      : 1;
  double get radius => comic && alignedPanel
      ? 3
      : neon
      ? 4
      : style == ButtonStyleId.shadcn
      ? 8
      : 0;
  List<BoxShadow> get shadows {
    if (brutal) {
      final offset = dark ? 3.0 : 5.0;
      return [BoxShadow(color: Color(edge), offsetX: offset, offsetY: offset)];
    }
    return style == ButtonStyleId.shadcn
        ? const [
            BoxShadow(color: Color(0x1a000000), offsetY: 1, blurRadius: 3),
            BoxShadow(color: Color(0x0f000000), offsetY: 1, blurRadius: 2),
          ]
        : const [];
  }

  Widget content(Card card) {
    if (card.child case final child?) return _text(child);
    final items = card.children ?? const <Widget>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: !card.fillWidth && items.every((item) => item is Text)
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      children: items.map(_text).toList(),
    );
  }

  Widget _text(Widget item) {
    if (style == ButtonStyleId.shadcn && item is Align && item.child is Text) {
      return Align(
        key: item.key,
        alignment: item.alignment,
        child: _text(item.child),
      );
    }
    if (item is! Text ||
        item.style != null ||
        item.family != null ||
        item.letterSpacing != null ||
        item.maxLines != null ||
        item.decoration != null ||
        item.transform != null ||
        item.muted ||
        item.overflow != null ||
        !item.selectable ||
        item.fontStyle != null ||
        item.whiteSpace != null) {
      return item;
    }
    // Plain card labels inherit the card's foreground. Explicit text
    // colors and the typography components keep their own roles.
    if (style == ButtonStyleId.shadcn &&
        item.role == TextRole.inline &&
        !item.heading &&
        item.color == null &&
        item.size == null) {
      return Text(
        item.data,
        key: item.key,
        weight: item.weight,
        textAlign: item.textAlign,
        softWrap: item.softWrap,
        lineHeight: item.lineHeight,
        style: TextStyle(
          color: Color(colors.cardForeground),
          height: item.lineHeight?.scale ?? 1.6,
        ),
      );
    }
    // Component typography uses the stylesheet's 16px baseline, independent
    // of the surrounding document's paragraph scale.
    final font = ascii
        ? 'ArcaneMono'
        : classic && !dark
        ? 'Pixelated MS Sans Serif'
        : 'Akzidenz-GroteskPro';
    if (item.role == TextRole.minorHeading &&
        item.size == FontSize.xl &&
        item.weight == FontWeight.w600 &&
        item.lineHeight == LineHeight.snug) {
      return Text.heading3(
        item.data,
        key: item.key,
        color: item.color,
        textAlign: item.textAlign,
        softWrap: item.softWrap,
        style: TextStyle(
          fontSize: 20,
          fontFamily: brutal ? 'Space Grotesk' : font,
          letterSpacing: minimal
              ? -.9
              : bold
              ? -.4
              : 0,
        ),
      );
    }
    if (item.role == TextRole.paragraph &&
        item.size == FontSize.base &&
        item.lineHeight == LineHeight.relaxed &&
        item.weight == null) {
      return Text.body(
        item.data,
        key: item.key,
        color: item.color,
        textAlign: item.textAlign,
        softWrap: item.softWrap,
        style: TextStyle(
          fontSize: 16,
          fontFamily: font,
          color: item.color == TextColor.muted
              ? Color(classic ? colors.foreground : colors.mutedForeground)
              : null,
        ),
      );
    }
    return item;
  }
}

/// A decorative preformatted drawing. Hosts keep it out of the accessible
/// label so the heading, description, and buttons read in order.
class EmptyIllustration extends AsciiArt {
  const EmptyIllustration()
    : super('   ✧   ·  ⋆\n  ╭──────╮\n  │  ∅   │\n  ╰──────╯');
}

Widget? themedEmptyState(ArcaneEmptyState state, ArcaneTheme theme) {
  final id = theme.controls?.buttonStyle;
  final palette = theme.colors.roles;
  if (id == null ||
      palette == null ||
      state.variant == EmptyStateStyle.compact) {
    return null;
  }
  final face = CardFace(id, palette);
  final factor = switch (state.size) {
    EmptyStateSize.sm => .75,
    EmptyStateSize.md => 1.0,
    EmptyStateSize.lg => 1.25,
  };
  final inset = (face.simple || face.ascii ? 24.0 : 32.0) * factor;
  final actions = [?state.action, ?state.secondaryAction];
  // Keep both vertical gaps on the action row so a native renderer can
  // count the button's transparent tap area towards the same space.
  final padding = EdgeInsets.fromLTRB(
    inset,
    inset,
    inset,
    actions.isEmpty ? inset : 0,
  );
  final gap =
      (face.simple
          ? 12.0
          : face.bold
          ? 16.0
          : face.classic
          ? 8.0
          : 0.0) *
      factor;
  final textFont = face.ascii || face.classic
      ? theme.font
      : 'Akzidenz-GroteskPro';
  final icon = state.icon;
  final headingSize = face.brutal
      ? 20.0
      : face.simple || face.comic
      ? 18.0
      : 18.72;
  final body = Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      if (icon != null) ...[
        _emptyIcon(face, icon, factor),
        SizedBox(height: gap),
      ],
      if (face.ascii) const EmptyIllustration(),
      Text(
        state.title,
        heading: true,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: face.brutal ? 'Space Grotesk' : textFont,
          fontSize: headingSize * factor,
          color: Color(palette.foreground),
          fontWeight: face.brutal
              ? FontWeight.w900
              : face.simple
              ? FontWeight.w600
              : FontWeight.bold,
          letterSpacing: face.brutal
              ? -.2
              : face.comic
              ? -.27
              : 0,
          height: face.comic
              ? 1.4
              : face.brutal
              ? 1.15
              : 1.6,
        ),
      ),
      if (state.description case final description?) ...[
        SizedBox(height: face.bold ? 8 * factor : gap),
        Text(
          description,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: textFont,
            fontSize: (face.bold ? 14 : 16) * factor,
            fontWeight: face.brutal ? FontWeight.w600 : FontWeight.normal,
            color: Color(
              face.ascii || face.classic
                  ? palette.foreground
                  : palette.mutedForeground,
            ),
            height: face.bold ? 1.5 : 1.6,
          ),
        ),
      ],
      if (actions.isNotEmpty)
        Padding(
          padding: EdgeInsets.only(
            top:
                gap +
                (face.bold
                        ? 12
                        : face.simple || face.classic
                        ? 8
                        : 0) *
                    factor,
            bottom: inset,
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: face.bold ? 12 : 8,
            runSpacing: 8,
            children: actions,
          ),
        ),
    ],
  );
  if (face.neon || face.classic || state.variant == EmptyStateStyle.card) {
    return Card(padding: padding, child: body);
  }
  return Padding(padding: padding, child: body);
}

Widget _emptyIcon(CardFace face, ArcaneGlyph icon, double factor) {
  final p = face.colors;
  final ink = face.simple
      ? Color(p.foreground).withOpacity(.6).value
      : face.bold
      ? p.primary
      : face.classic
      ? (face.dark ? 0xffaaaaaa : 0xff808080)
      : p.mutedForeground;
  final side = 64 * factor;
  final shadow = face.dark ? 2.0 : 3.0;
  return Container(
    width: face.bold ? side : icon.size.pixels,
    height: face.bold
        ? side
        : face.simple
        ? 48
        : face.ascii
        ? 27.6
        : 31.6,
    alignment: face.bold || face.simple
        ? Alignment.center
        : Alignment.topCenter,
    padding: face.simple ? const EdgeInsets.only(top: 10) : null,
    decoration: face.brutal
        ? BoxDecoration(
            color: Color(face.dark ? 0xff33332d : 0xfff5f0e8),
            border: Border(color: Color(face.edge), width: 3),
            boxShadow: [
              BoxShadow(
                color: Color(face.edge),
                offsetX: shadow,
                offsetY: shadow,
              ),
            ],
          )
        : null,
    child: face.classic && icon.name == 'search'
        ? classicSearchGlyph(icon.size.pixels)
        : face.ascii && icon.name == 'search'
        ? const Icon('⌕', label: '', size: 24)
        : Icon.catalogue(
            ({size = IconSize.md}) => icon.sized(size),
            size: icon.size,
            tint: Color(ink),
          ),
  );
}

/// The native fallback uses positioned blocks. Hosts with vector support
/// can draw the same 16-unit toolbar glyph without rounding each block.
final class ClassicSearchGlyph extends SizedBox {
  const ClassicSearchGlyph({required double size, required Widget child})
    : super(width: size, height: size, child: child);
}

ClassicSearchGlyph classicSearchGlyph(double size) {
  final unit = size / 16;
  Widget block(int x, int y, int width, int height, int color) => Positioned(
    left: x * unit,
    top: y * unit,
    width: width * unit,
    height: height * unit,
    child: Container(color: Color(color)),
  );
  const black = 0xff111111, glass = 0xff7bdfff, white = 0xffffffff;
  return ClassicSearchGlyph(
    size: size,
    child: Stack(
      children: [
        block(3, 0, 5, 11, black),
        block(1, 1, 9, 9, black),
        block(0, 3, 11, 5, black),
        for (int i = 0; i < 6; i++) block(8 + i, 8 + i, 3, 3, black),
        block(3, 1, 5, 9, glass),
        block(2, 2, 7, 7, glass),
        block(1, 3, 9, 5, glass),
        block(3, 3, 3, 1, white),
        block(3, 4, 1, 2, white),
      ],
    ),
  );
}
