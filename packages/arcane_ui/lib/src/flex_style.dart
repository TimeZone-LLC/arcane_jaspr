part of 'package:arcane_ui/src/widgets.dart';

enum FlexDirection {
  row(Axis.horizontal, 'row'),
  rowReverse(Axis.horizontal, 'row-reverse'),
  column(Axis.vertical, 'column'),
  columnReverse(Axis.vertical, 'column-reverse');

  final Axis axis;
  final String css;
  const FlexDirection(this.axis, this.css);
}

enum AlignItems {
  stretch(CrossAxisAlignment.stretch),
  flexStart(CrossAxisAlignment.start),
  flexEnd(CrossAxisAlignment.end),
  center(CrossAxisAlignment.center),
  baseline(CrossAxisAlignment.baseline);

  final CrossAxisAlignment alignment;
  const AlignItems(this.alignment);
  String get css => alignment.css;
}

enum JustifyContent {
  flexStart(MainAxisAlignment.start),
  flexEnd(MainAxisAlignment.end),
  center(MainAxisAlignment.center),
  spaceBetween(MainAxisAlignment.spaceBetween),
  spaceAround(MainAxisAlignment.spaceAround),
  spaceEvenly(MainAxisAlignment.spaceEvenly);

  final MainAxisAlignment alignment;
  const JustifyContent(this.alignment);
  String get css => alignment.css;
}

/// Typed flex properties shared by [Row], [Column] and [Flex].
/// Like Jaspr, apply alignItems and justifyContent after axis alignments.
class ArcaneStyleData {
  final FlexDirection? flexDirection;
  final MainAxisAlignment? mainAxisAlignment;
  final CrossAxisAlignment? crossAxisAlignment;
  final AlignItems? alignItems;
  final JustifyContent? justifyContent;
  final Gap? gap, rowGap, columnGap;

  const ArcaneStyleData({
    this.flexDirection,
    this.mainAxisAlignment,
    this.crossAxisAlignment,
    this.alignItems,
    this.justifyContent,
    this.gap,
    this.rowGap,
    this.columnGap,
  });

  static const spaced = ArcaneStyleData(gap: Gap.md);
  static const spacedLg = ArcaneStyleData(gap: Gap.lg);
  static const spacedSm = ArcaneStyleData(gap: Gap.sm);
  static const spacedXs = ArcaneStyleData(gap: Gap.xs);
  static const spacedXl = ArcaneStyleData(gap: Gap.xl);

  MainAxisAlignment? get _main =>
      justifyContent?.alignment ?? mainAxisAlignment;
  CrossAxisAlignment? get _cross => alignItems?.alignment ?? crossAxisAlignment;

  ArcaneStyleData merge(ArcaneStyleData? other) => other == null
      ? this
      : copyWith(
          flexDirection: other.flexDirection,
          mainAxisAlignment: other.mainAxisAlignment,
          crossAxisAlignment: other.crossAxisAlignment,
          alignItems: other.alignItems,
          justifyContent: other.justifyContent,
          gap: other.gap,
          rowGap: other.rowGap,
          columnGap: other.columnGap,
        );

  ArcaneStyleData copyWith({
    FlexDirection? flexDirection,
    MainAxisAlignment? mainAxisAlignment,
    CrossAxisAlignment? crossAxisAlignment,
    AlignItems? alignItems,
    JustifyContent? justifyContent,
    Gap? gap,
    Gap? rowGap,
    Gap? columnGap,
  }) => ArcaneStyleData(
    flexDirection: flexDirection ?? this.flexDirection,
    mainAxisAlignment: mainAxisAlignment ?? this.mainAxisAlignment,
    crossAxisAlignment: crossAxisAlignment ?? this.crossAxisAlignment,
    alignItems: alignItems ?? this.alignItems,
    justifyContent: justifyContent ?? this.justifyContent,
    gap: gap ?? this.gap,
    rowGap: rowGap ?? this.rowGap,
    columnGap: columnGap ?? this.columnGap,
  );

  Map<String, String> toMap() => {
    'flex-direction': ?flexDirection?.css,
    'justify-content': ?_main?.css,
    'align-items': ?_cross?.css,
    'gap': ?gap?.css,
    'row-gap': ?rowGap?.css,
    'column-gap': ?columnGap?.css,
  };
}
