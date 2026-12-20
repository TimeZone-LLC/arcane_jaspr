import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// The stylesheet composites all seven headings together. This keeps the
/// antialiasing of the text intact before it is blended with the surface.
class CalendarWeekdays extends Row {
  const CalendarWeekdays({required super.children, required super.spacing});

  double get opacity => .7;
}

/// A date dropdown already owns its outer frame and caps the calendar width.
class CalendarPopup extends InheritedWidget {
  const CalendarPopup({required super.child});

  @override
  bool updateShouldNotify(CalendarPopup oldWidget) => false;
}

/// Both adapters share the same month geometry and date styling. The host
/// supplies interactive button rendering and the calendar owns its state.
class CalendarFace {
  final ButtonStyleId style;
  final ThemePalette palette;
  const CalendarFace(this.style, this.palette);

  bool get ascii => style == ButtonStyleId.ascii;
  bool get minimal => style == ButtonStyleId.minimalism;
  bool get classic => style == ButtonStyleId.win95;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get neon => style == ButtonStyleId.neon;
  bool get shadcn => style == ButtonStyleId.shadcn;
  bool get dark => palette.isDark;
  int get edge => brutal
      ? (dark ? 0xff080808 : 0xff000000)
      : comic
      ? (dark ? 0xff111315 : 0xff171717)
      : palette.border;
  double get corner => shadcn
      ? 4
      : neon
      ? 2
      : comic
      ? 1
      : 0;
  double get lineHeight => classic
      ? 1
      : brutal
      ? 1.7
      : comic
      ? 1.5
      : 1.6;
  double get navWidth => ascii
      ? 44
      : classic
      ? 27.2
      : minimal
      ? 27.65
      : comic
      ? 23.68
      : 22;
  double get navHeight => ascii
      ? 44
      : classic
      ? 27.2
      : comic
      ? 36
      : brutal
      ? 37.2
      : 35.6;
  double get todayHeight => classic
      ? 20
      : comic
      ? 29.55
      : navHeight;
  double get todayWidth => ascii
      ? 94.05
      : classic
      ? (dark ? 60.08 : 62.45)
      : minimal
      ? 66.18
      : comic
      ? 66.29
      : 57.69;

  // Two pairs of one-pixel highlights and shadows form the Win95 bevel.
  Widget _panel(Widget child, {required bool raised}) {
    final light = dark ? 0xff8e8e8e : 0xffffffff;
    final mid = dark ? 0xff646464 : 0xffdfdfdf;
    final low = dark ? 0xff1c1c1c : 0xff808080;
    const black = 0xff000000;
    Widget layer(int high, int shade, Widget content) => Container(
      color: Color(shade),
      padding: const EdgeInsets.only(bottom: 1, right: 1),
      child: Container(
        color: Color(high),
        padding: const EdgeInsets.only(top: 1, left: 1),
        child: content,
      ),
    );
    return layer(
      raised ? light : low,
      raised ? black : light,
      layer(
        raised ? mid : black,
        raised ? low : mid,
        Container(
          color: Color(
            raised
                ? palette.card
                : dark
                ? 0xff242424
                : 0xffffffff,
          ),
          padding: EdgeInsets.all(raised ? 2 : 1),
          child: child,
        ),
      ),
    );
  }

  Widget build({
    required DateTime month,
    required DateTime? today,
    required int firstDay,
    required int offset,
    required bool weekNumbers,
    required bool showToday,
    required VoidCallback? previous,
    required VoidCallback? next,
    required VoidCallback? goToday,
    required String? hint,
    required Button Function(int) day,
  }) => LayoutBuilder(
    builder: (context, bounds) {
      final popup =
          context.dependOnInheritedWidgetOfExactType<CalendarPopup>() != null;
      final scale = math.max(1.0, bounds.textScale);
      final columns = weekNumbers ? 8 : 7;
      final plain = ascii || neon;
      final inset = plain
          ? 0.0
          : classic
          ? (popup ? 3.0 : 7.0)
          : brutal
          ? 15.0
          : 13.0;
      final preferred = ascii
          ? 384.0
          : classic
          ? (dark ? 288.0 : 290.8125)
          : 320.0;
      // Keep six rows of usable day targets when the columns narrow.
      final gap = classic ? 1.0 : 4.0;
      final (minDayWidth, minDayHeight) = switch (style) {
        ButtonStyleId.ascii => (30.0, 44.0),
        ButtonStyleId.win95 => (26.0, 27.2),
        _ => (24.0, 36.0),
      };
      // Compact dropdowns can narrow the day columns while retaining the
      // normal row height. At larger text scales preserve horizontal scroll.
      final minWidth = (popup ? 19.0 : minDayWidth) * scale;
      final minHeight = minDayHeight * scale;
      final width = math.max(
        2 * inset + (columns - 1) * gap + columns * minWidth,
        math.min(bounds.maxWidth, preferred * scale),
      );
      final side = (width - 2 * inset - gap * (columns - 1)) / columns;
      final dayHeight = math.max(side, minHeight);
      final monthWidth = width / scale;
      final labelHeight =
          (classic
              ? 22.4
              : brutal
              ? 20.4
              : comic
              ? 18.0
              : 19.2) *
          scale;
      Widget heading(String label, {bool week = false}) => Container(
        alignment: Alignment.center,
        width: week ? side : null,
        height: week
            ? dayHeight
            : ascii
            ? null
            : labelHeight,
        padding: ascii && !week
            ? EdgeInsets.symmetric(vertical: 7.2 * scale)
            : null,
        child: Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: ascii
                ? (monthWidth * .046).clamp(12.0, 14.4)
                : classic
                ? math.min(15.2, side / (2.5 * scale))
                : 12,
            fontWeight: classic ? FontWeight.bold : FontWeight.normal,
            color: Color(
              ascii || week ? palette.mutedForeground : palette.foreground,
            ),
            height: lineHeight,
          ),
        ),
      );
      CalendarButton nav(
        String label,
        String name,
        VoidCallback? callback, {
        bool today = false,
      }) => CalendarButton(
        this,
        Button(
          label: label,
          semanticLabel: name,
          onPressed: callback,
          disabled: callback == null,
        ),
        (today ? todayWidth : navWidth) * scale,
        (today ? todayHeight : navHeight) * scale,
        todayAction: today,
      );
      final days = DateTime(month.year, month.month + 1, 0).day;
      final grid = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          for (int n = 1 - offset; n < 43 - offset; n += 7)
            Row(
              spacing: gap,
              children: [
                if (weekNumbers)
                  heading(
                    '${isoWeek(DateTime(month.year, month.month, n + (4 - firstDay) % 7))}',
                    week: true,
                  ),
                for (int i = n; i < n + 7; i++)
                  CalendarButton(
                    this,
                    day(i),
                    side,
                    dayHeight,
                    minHeight: minHeight,
                    monthWidth: monthWidth,
                    outside: i < 1 || i > days,
                    today: today == DateTime.utc(month.year, month.month, i),
                  ),
              ],
            ),
        ],
      );
      final rule = Expanded(
        child: Center(
          child: Text(
            '┄' * 24,
            selectable: false,
            softWrap: false,
            overflow: TextOverflow.clip,
            style: TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Color(
                PaletteGenerator.blendColors(
                  palette.primary,
                  palette.background,
                  .56,
                ),
              ),
            ),
          ),
        ),
      );
      final header = Row(
        spacing: classic ? 3 : 0,
        children: [
          nav('‹', 'Previous month', previous),
          Expanded(
            child: Center(
              child: Text(
                '${_months[month.month - 1]} ${month.year}',
                style: TextStyle(
                  fontSize: classic ? 17.6 : 16,
                  height: classic ? 1.2 : lineHeight,
                  letterSpacing: ascii ? .64 : 0,
                  fontWeight: ascii || classic
                      ? FontWeight.bold
                      : FontWeight.w500,
                ),
              ),
            ),
          ),
          nav('›', 'Next month', next),
        ],
      );
      final body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: classic ? 3 : 8,
        children: [
          if (classic)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
              child: header,
            )
          else
            header,
          if (showToday)
            Row(
              mainAxisAlignment: ascii || classic
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              // The original ASCII separator leaves one monospace cell
              // between the rail and the Today action.
              spacing: ascii ? 16 * .602 : 8,
              children: [
                if (ascii) rule,
                nav('Today', 'Today', goToday, today: true),
                if (ascii) rule,
              ],
            ),
          if (hint != null) Text(hint),
          if (minimal)
            Container(height: 1, color: Color(palette.border).withAlpha(80)),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: classic ? 3 : 0,
              vertical: classic ? 2 : 0,
            ),
            child: CalendarWeekdays(
              spacing: gap,
              children: [
                if (weekNumbers) heading('#'),
                for (int i = 0; i < 7; i++)
                  heading(_weekdays[(firstDay + i) % 7]),
              ],
            ),
          ),
          if (minimal)
            Container(height: 1, color: Color(palette.border).withAlpha(80)),
          if (classic) _panel(grid, raised: false) else grid,
        ],
      );
      final shadow = dark ? 3.0 : 5.0;
      Widget calendar = SizedBox(
        width: width,
        child: classic
            ? (popup ? body : _panel(body, raised: true))
            : plain
            ? body
            : Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Color(palette.card),
                  borderRadius: shadcn || comic ? Radius.md : null,
                  border: Border(color: Color(edge), width: brutal ? 3 : 1),
                  boxShadow: [
                    if (brutal)
                      BoxShadow(
                        color: Color(edge),
                        offsetX: shadow,
                        offsetY: shadow,
                      ),
                  ],
                ),
                child: body,
              ),
      );
      if (width > bounds.maxWidth) {
        calendar = SizedBox(
          width: bounds.maxWidth,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: calendar,
          ),
        );
      }
      return Align(alignment: Alignment.topCenter, child: calendar);
    },
  );
}

class CalendarButton extends Button {
  final CalendarFace face;
  final double width, height, minHeight, monthWidth;
  final bool outside, todayAction, today;
  CalendarButton(
    this.face,
    Button source,
    this.width,
    this.height, {
    this.minHeight = 0,
    this.monthWidth = 384,
    this.today = false,
    this.outside = false,
    this.todayAction = false,
  }) : super(
         label: source.label,
         semanticLabel: source.semanticLabel,
         pressed: source.pressed,
         disabled: source.disabled,
         onPressed: source.onPressed,
         variant: source.variant,
       );

  ThemePalette get palette => face.palette;
  bool get day => pressed != null;
  bool get active => pressed == true;
  bool get underline => face.ascii && active && monthWidth <= 272;
  bool get bracketed => face.ascii && active && !underline;
  bool get raised => !day && face.classic;
  String get caption => face.comic && todayAction
      ? label!.toUpperCase()
      : face.ascii && todayAction
      ? '[ Today ]'
      : bracketed
      ? '[$label]'
      : label!;
  double get sizePx => face.ascii
      ? (todayAction
            ? 14.4
            : day
            ? (monthWidth * .044).clamp(13.0, 16.0)
            : 18.4)
      : face.classic
      ? (todayAction ? 15.2 : 16.8)
      : face.comic && todayAction
      ? 13
      : 16;
  double get lineHeight => face.comic && todayAction ? 1.35 : face.lineHeight;
  bool get bold => face.comic || face.brutal && day || face.ascii && active;
  double get opacity => disabled
      ? .4
      : outside && !face.minimal && !face.ascii && !active
      ? .4
      : 1;
  double get shadow => face.brutal && active ? (face.dark ? 1 : 2) : 0;
  int get ink {
    if (active) {
      if (face.ascii) return palette.secondaryForeground;
      if (face.classic) return 0xffffffff;
      if (!face.comic) return palette.primaryForeground;
    }
    if (face.ascii && !day) return palette.primary;
    if (outside && face.classic) return face.dark ? 0xffaaaaaa : 0xff808080;
    if (outside && (face.ascii || face.minimal)) return palette.mutedForeground;
    return palette.foreground;
  }

  int get fill {
    if (raised) return palette.card;
    if (!active || face.ascii) return 0;
    if (face.classic) return face.dark ? 0xff254f98 : 0xff000080;
    if (face.comic) return face.dark ? 0xff383d44 : 0xffe5dfd2;
    return palette.primary;
  }

  double get lineWidth => active && (face.brutal || face.comic)
      ? 2
      : today && !active || !day && !face.comic && !raised && !face.ascii
      ? 1
      : 0;
  int get lineColor => today && !active
      ? palette.primary
      : active && face.comic && face.dark
      ? 0xff767b83
      : active
      ? face.edge
      : palette.border;
}
