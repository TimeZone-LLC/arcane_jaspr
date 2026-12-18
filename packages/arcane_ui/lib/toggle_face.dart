import 'package:arcane_ui/arcane_ui.dart';

// Keep the original toggle's state, callbacks, keys and field ownership.
// Other buttons using aria-pressed (for example a pause action) keep their
// ordinary button styles.
Widget renderToggle(StatelessWidget owner, BuildContext context) {
  final theme = context.theme;
  final style = theme.controls?.buttonStyle;
  final palette = theme.colors.roles;
  final result = owner.build(context);
  if (style == null || palette == null) return result;
  final node = result is InheritedWidget ? result.child : result;
  if (owner is ArcaneToggleButton && node is Button) {
    return ArcaneFieldScope.bind(
      context,
      owner,
      ToggleFace(node, style, palette, false),
    );
  }
  if (owner is! ArcaneToggleGroup ||
      node is! ControlGroup ||
      node.child is! Wrap) {
    return result;
  }
  final gap = owner.joined
      ? 0.0
      : switch (style) {
          ButtonStyleId.ascii => 7.70625,
          ButtonStyleId.neon || ButtonStyleId.win95 => 0.0,
          ButtonStyleId.neucomic => 6.0,
          _ => 4.0,
        };
  Widget items = Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: gap,
    runSpacing: gap,
    children: [
      for (final item in (node.child as Wrap).children)
        if (item is Button)
          ToggleFace(
            item,
            style,
            palette,
            true,
            outline: owner.variant == ToggleGroupVariant.outline,
          )
        else
          item,
    ],
  );
  if (style == ButtonStyleId.neubrutalism) {
    final edge = Color(palette.isDark ? 0xff080808 : 0xff000000);
    final offset = palette.isDark ? 1.0 : 2.0;
    items = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Color(palette.card),
        border: Border.all(color: edge, width: 3),
        boxShadow: [BoxShadow(color: edge, offsetX: offset, offsetY: offset)],
      ),
      child: items,
    );
  }
  return ArcaneFieldScope.bind(
    context,
    owner,
    ControlGroup(id: node.id, label: node.label, child: items),
  );
}

class ToggleFace extends Button {
  final ButtonStyleId style;
  final ThemePalette palette;
  final bool grouped, outline;
  ToggleFace(
    Button button,
    this.style,
    this.palette,
    this.grouped, {
    this.outline = false,
  }) : super(
         id: button.id,
         key: button.key,
         label: button.label,
         icon: button.icon,
         child: button.child,
         pressed: button.pressed,
         disabled: button.disabled,
         variant: button.variant,
         size: button.size,
         onPressed: button.onPressed,
       );

  bool get ascii => style == ButtonStyleId.ascii;
  bool get classic => style == ButtonStyleId.win95;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get minimal => style == ButtonStyleId.minimalism;
  bool get shadcn => style == ButtonStyleId.shadcn;
  bool get plain => style == ButtonStyleId.neon || classic && grouped;
  bool get active => pressed == true;
  bool get framed => ascii && grouped && active;
  bool get dark => palette.isDark;
  int get edge => dark ? 0xff080808 : 0xff000000;
  double get shadow => brutal && (!grouped || active) ? (dark ? 1 : 2) : 0;
  double get factor => size == ButtonSize.sm
      ? .875
      : size == ButtonSize.lg
      ? 1.15
      : 1;
  double get faceHeight =>
      factor *
      (ascii
          ? (grouped ? 44 : 25.6)
          : plain
          ? 19
          : classic
          ? 28.8
          : comic || brutal
          ? (grouped ? 38 : 41.6)
          : 36);
  double get minimum =>
      minimal || shadcn || grouped && (comic || brutal) ? faceHeight : 0;
  double get paddingX =>
      factor *
      (ascii
          ? (grouped ? 11.2 : 0)
          : plain
          ? 0
          : classic
          ? 14.4
          : comic || brutal
          ? (grouped ? 16 : 17.6)
          : 8);
  double get fontSize =>
      factor *
      (plain
          ? 13.3333
          : ascii || classic
          ? 16
          : comic
          ? 13
          : 14);
  double get line => ascii
      ? 1.6
      : classic && !grouped
      ? 1
      : comic
      ? 1.35
      : minimal || shadcn
      ? 20 / 14
      : 1.15;
  double get tracking => comic
      ? .585
      : brutal
      ? (grouped ? .28 : .84)
      : 0;
  int get weight => plain || classic
      ? 400
      : ascii
      ? (framed ? 700 : 400)
      : comic || brutal && grouped
      ? 800
      : brutal
      ? 600
      : 500;
  String? get font => plain
      ? 'Arial'
      : ascii
      ? 'ArcaneMono'
      : minimal
      ? 'Hack'
      : brutal
      ? 'Space Grotesk'
      : null;
  int get ink => framed
      ? palette.secondaryForeground
      : brutal && active
      ? palette.primaryForeground
      : (shadcn || minimal) && active
      ? palette.accentForeground
      : palette.foreground;
  int get fill => plain
      ? (dark ? 0xff6b6b6b : 0xffefefef)
      : classic
      ? palette.card
      : ascii
      ? 0
      : comic
      ? (active ? (dark ? 0xff383d44 : 0xffe5dfd2) : palette.card)
      : brutal
      ? (active
            ? palette.primary
            : grouped
            ? 0
            : palette.card)
      : active
      ? palette.accent
      : 0;
  // Windows 95 paints an outset border on the grouped browser controls.
  int get bevelLight => dark ? 0xffffffff : 0xffa8a8a8;
  int get bevelDark => dark ? 0xffababab : 0xff545454;

  int get borderInk => plain
      ? palette.foreground
      : comic
      ? (dark ? 0xff767b83 : 0xff171717)
      : grouped && !active && !outline && brutal
      ? 0
      : brutal
      ? edge
      : grouped && !outline
      ? 0
      : palette.input;
  double get borderSize => plain
      ? 2
      : classic || ascii
      ? 0
      : comic
      ? 2
      : brutal
      ? (grouped ? 2 : 3)
      : 1;
  double get corner => shadcn
      ? 8
      : plain && !classic
      ? 3
      : 0;
}
