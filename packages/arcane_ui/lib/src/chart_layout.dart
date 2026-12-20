part of 'package:arcane_ui/src/components.dart';

/// Match the original sheets' row labels, bars and value columns.
Widget _chartLayout(
  ArcaneChart chart,
  ArcaneTheme theme,
  ButtonStyleId style,
  ThemePalette palette,
) {
  final points = chart.points;
  final values = [
    for (final point in points)
      point.value.isFinite ? point.value.toDouble() : 0.0,
  ];
  final low = values.fold<double>(0, math.min);
  final high = values.fold<double>(0, math.max);
  final peak = math.max(-low, high);
  final ink = Color(palette.foreground);
  final face = CardFace(style, palette);
  final ascii = face.ascii, classic = face.classic, neon = face.neon;
  final comic = face.comic, brutal = face.brutal, bold = face.bold;
  final outline = Color(face.edge);
  final minimal = face.minimal;
  // The Minimalism track has a 1px rule outside a 2px gap. Reserve that
  // space inside the row gap so the fill retains the same usable width.
  const ruleInset = 3.0;
  final leading = comic
      ? 1.5
      : brutal
      ? 1.7
      : 1.6;
  final fill = chart.color ?? Color(palette.primary);
  final font = theme.font;
  Widget text(
    String value,
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w400,
    bool end = false,
    bool heading = false,
  }) {
    final typography = TextStyle(
      fontSize: size,
      height: chart.lineHeight ?? (heading && classic ? 1.3 : leading),
      fontFamily: heading && brutal ? theme.fonts?.headingOrSans : font,
      fontWeight: weight,
      color: color ?? ink,
      letterSpacing: heading && bold ? .64 : 0,
      tabularFigures: end && (minimal || classic || bold) ? true : null,
    );
    return Collection(
      children: [
        Text(
          value,
          role: TextRole.paragraph,
          textAlign: end ? TextAlign.end : TextAlign.start,
          style: typography,
        ),
      ],
    );
  }

  Widget row(int i, double width) {
    final point = points[i];
    final fraction = peak == 0 ? 0.0 : values[i].abs() / peak;
    if (ascii) {
      final ticks = (fraction * 96).round();
      final full = ticks ~/ 8, rest = ticks % 8;
      final sign = low < 0 ? (values[i] < 0 ? '−' : ' ') : '';
      final track =
          sign +
          '█' * full +
          (rest == 0 ? '' : ' ▏▎▍▌▋▊▉'[rest]) +
          '░' * (12 - full - (rest == 0 ? 0 : 1));
      return Row(
        spacing: 4.515,
        children: [
          Expanded(child: text(point.label, 15)),
          Flexible(
            flex: 2,
            child: text(track, math.min(16.0, width * .05), color: fill),
          ),
          Expanded(
            child: text(
              '${point.value}',
              15,
              end: true,
              color: Color(palette.warning),
            ),
          ),
        ],
      );
    }
    if (neon) {
      return Collection(
        gap: 0,
        children: [text(point.label, 16), text('${point.value}', 16)],
      );
    }
    final size = classic ? 12.8 : 12.0;
    return Row(
      spacing: bold
          ? 10
          : minimal
          ? 8 - ruleInset
          : 8,
      children: [
        SizedBox(
          width: classic ? 72 : 80,
          child: text(
            point.label,
            size,
            color: classic ? ink : Color(palette.mutedForeground),
          ),
        ),
        Expanded(
          child: Container(
            padding: minimal ? const EdgeInsets.all(ruleInset - 1) : null,
            decoration: minimal
                ? BoxDecoration(
                    border: Border.all(color: outline.withAlpha(115)),
                  )
                : bold
                ? BoxDecoration(
                    border: Border.all(color: outline, width: comic ? 1 : 2),
                  )
                : null,
            child: ProgressBar(
              value: fraction,
              label: point.label,
              indicatorColor: fill.value,
              trackColor: palette.muted,
              height: classic
                  ? 16
                  : comic
                  ? 12
                  : brutal
                  ? 10
                  : 8,
            ),
          ),
        ),
        // The numeric face advances by .562em per digit. The simple
        // sheets reserve three digits and the heavy sheets reserve two.
        SizedBox(
          width: classic ? 32 : size * (bold ? 1.125 : 1.685),
          child: text(
            '${point.value}',
            size,
            end: true,
            weight: classic ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Collection chartBody(double width) => Collection(
    gap: ascii
        ? 8.8
        : classic
        ? 8
        : neon
        ? 0
        : bold
        ? 14
        : 12,
    children: [
      if (chart.title case final title?)
        text(
          title,
          classic ? 14.4 : 16,
          heading: true,
          color: face.simple ? Color(palette.cardForeground) : ink,
          weight: ascii || classic
              ? FontWeight.w700
              : neon
              ? FontWeight.w400
              : FontWeight.w600,
        ),
      if (chart.description case final description?)
        text(description, 14, color: Color(palette.mutedForeground)),
      if (ascii && values.length > 1)
        Collection(
          children: [
            Text(
              asciiWaveform([
                for (final value in values)
                  high == low ? 0 : (value - low) / (high - low),
              ]),
              role: TextRole.paragraph,
              whiteSpace: WhiteSpace.pre,
              selectable: false,
              style: TextStyle(
                fontSize: math.min(21.6, width * .054),
                fontFamily: font,
                height: 1,
                color: Color(palette.accentForeground),
              ),
            ),
          ],
        ),
      for (int i = 0; i < points.length; i++) row(i, width),
    ],
  );
  // Both ASCII faces are sized relative to the chart, including when the
  // chart sits in a narrow card on a wide screen.
  if (ascii) {
    return LayoutBuilder(builder: (_, bounds) => chartBody(bounds.maxWidth));
  }
  final content = chartBody(double.infinity);
  if (classic) {
    final dark = palette.isDark;
    // Two one-pixel inset edges, included in the original 12px padding.
    Widget inset(Widget child, int shadow, int highlight) => Container(
      color: Color(highlight),
      padding: const EdgeInsets.only(bottom: 1, right: 1),
      child: Container(
        color: Color(shadow),
        padding: const EdgeInsets.only(top: 1, left: 1),
        child: child,
      ),
    );
    return inset(
      inset(
        Container(
          color: Color(dark ? 0xff242424 : 0xffffffff),
          padding: const EdgeInsets.all(10),
          child: content,
        ),
        0xff000000,
        dark ? 0xff646464 : 0xffdfdfdf,
      ),
      dark ? 0xff1c1c1c : 0xff808080,
      dark ? 0xff8e8e8e : 0xffffffff,
    );
  }
  final shadow = palette.isDark ? 2.0 : 3.0;
  return Container(
    padding: EdgeInsets.all(
      neon
          ? 0
          : bold
          ? 20
          : 16,
    ),
    decoration: BoxDecoration(
      color: neon ? null : Color(palette.card),
      border: neon
          ? null
          : Border.all(
              color: outline,
              width: brutal
                  ? 3
                  : comic
                  ? 2
                  : 1,
            ),
      borderRadius: style == ButtonStyleId.shadcn ? Radius.md : Radius.none,
      boxShadow: brutal
          ? [BoxShadow(color: outline, offsetX: shadow, offsetY: shadow)]
          : face.shadows,
    ),
    child: content,
  );
}
