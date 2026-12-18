part of '../arcane_ui_theme.dart';

/// Typography and spacing for a stylesheet field's fixed label. All values
/// are logical pixels, including the absolute height of one line of text.
typedef FieldLabelMetrics = ({double size, double lineHeight, double gap});

/// Field metrics from the original stylesheets. Heights describe the visible
/// control. Hosts can keep a larger touch target and expand for scaled text.
class FieldFace {
  final ButtonStyleId style;
  final ThemePalette palette;
  final String font, labelFont;
  final ButtonSize size;
  final bool multiline, select, scenePicker;
  final FieldLabelMetrics? labelMetrics;
  const FieldFace._(
    this.style,
    this.palette,
    this.font,
    this.labelFont,
    this.size,
    this.multiline,
    this.select,
    this.scenePicker,
    this.labelMetrics,
  );

  bool get ascii => style == ButtonStyleId.ascii;
  bool get minimal => style == ButtonStyleId.minimalism;
  bool get classic => style == ButtonStyleId.win95;
  bool get shadcn => style == ButtonStyleId.shadcn;
  bool get neon => style == ButtonStyleId.neon;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get _dark => palette.isDark;
  bool get _compact => shadcn || minimal;

  double get fontSize => scenePicker && size == ButtonSize.sm
      ? 13.6
      : _compact || (neon && !multiline && !select)
      ? 14
      : 16;
  double get lineHeight {
    if (scenePicker) return fontSize * 1.55;
    if (_compact) return 20;
    if (classic) {
      return multiline
          ? 22.4
          : _dark
          ? 21
          : 18;
    }
    if (neon) return multiline ? 26 : 22.4;
    return brutal && multiline ? 26 : 24;
  }

  int get weight => comic
      ? 500
      : brutal && select
      ? 600
      : brutal && multiline
      ? 500
      : 400;
  double get height {
    if (multiline) return 0;
    if (scenePicker) return 44;
    final base = switch (style) {
      ButtonStyleId.ascii => 51.2,
      ButtonStyleId.minimalism || ButtonStyleId.shadcn => 36.0,
      ButtonStyleId.neon => 40.0,
      ButtonStyleId.win95 => select ? 46.0 : lineHeight + 9.6,
      ButtonStyleId.neucomic => select ? 44.0 : 46.0,
      ButtonStyleId.neubrutalism => select ? 40.0 : 46.0,
    };
    return base +
        switch (size) {
          ButtonSize.sm || ButtonSize.iconSm => -4,
          ButtonSize.lg || ButtonSize.iconLg => 8,
          _ => 0,
        };
  }

  /// Intrinsic width of a single-line editor next to an action.
  double get groupedWidth => switch (style) {
    ButtonStyleId.ascii => 246.5625,
    ButtonStyleId.minimalism => 200,
    ButtonStyleId.win95 => _dark ? 150 : 167,
    ButtonStyleId.neucomic => 204,
    ButtonStyleId.neubrutalism => 175,
    ButtonStyleId.shadcn || ButtonStyleId.neon => 154,
  };

  // Indexed verification inputs have their own pitch, independent of the
  // width and padding of a normal text editor.
  double get digitWidth => switch (style) {
    ButtonStyleId.ascii => 24,
    ButtonStyleId.win95 => 27.2,
    ButtonStyleId.neon => 44,
    ButtonStyleId.neucomic || ButtonStyleId.neubrutalism => 52,
    ButtonStyleId.minimalism || ButtonStyleId.shadcn => 36,
  };
  double get digitHeight => ascii
      ? 44
      : classic
      ? 32
      : neon
      ? 40
      : digitWidth;
  double get digitGap => switch (style) {
    ButtonStyleId.ascii => 5.78,
    ButtonStyleId.win95 => 4.8,
    ButtonStyleId.neon => 0,
    ButtonStyleId.neucomic || ButtonStyleId.neubrutalism => 10,
    ButtonStyleId.minimalism || ButtonStyleId.shadcn => 8,
  };
  double get digitSize => classic ? 17.6 : fontSize;
  String get digitFont => brutal ? 'Hack' : font;
  double digitOffset(bool filled) => brutal && filled ? 2 : 0;
  int get hintWeight => !multiline && brutal
      ? 500
      : comic
      ? 400
      : weight;
  int get digitWeight => ascii
      ? 400
      : classic
      ? 700
      : brutal
      ? 800
      : neon
      ? 600
      : 500;
  int digitFill(bool filled) {
    if (ascii) return 0;
    if (comic) return filled ? palette.muted : palette.card;
    if (brutal && filled) return palette.primary;
    return fill;
  }

  int digitInk(bool filled) => ascii
      ? palette.primary
      : brutal && filled
      ? palette.primaryForeground
      : ink;

  double get paddingX {
    if (scenePicker) return 3.853125;
    if (ascii) return multiline || select ? 9.6328125 : 6.4;
    if (classic) {
      return multiline
          ? 8
          : select
          ? 6
          : 6.4;
    }
    if (brutal || comic) return select ? 14 : 16;
    return 12;
  }

  double get paddingY {
    if (ascii) {
      return multiline
          ? 9.6328125
          : select
          ? 8
          : 12.8;
    }
    if (classic) {
      return multiline
          ? 6.4
          : select
          ? 2
          : 4.8;
    }
    if (_compact) return multiline ? 8 : 4;
    if (neon) return multiline || select ? 8 : 0;
    return select ? 0 : 10.8;
  }

  // A form field owns its own label and help text, independently of the
  // control it contains.
  double get formLabelSize => classic
      ? 16
      : comic
      ? 12
      : 14;
  double get formLabelHeight => comic ? 1.4 : 1.375;
  int get formLabelWeight => comic || brutal
      ? 800
      : classic
      ? 700
      : 500;
  double get descriptionSize => classic
      ? 18
      : comic || brutal
      ? 13
      : 14;
  int get descriptionWeight => comic || brutal ? 600 : 400;
  int get descriptionInk => classic ? ink : palette.mutedForeground;

  double get labelSize {
    if (labelMetrics case final metrics?) return metrics.size;
    if (comic) return 12;
    if (select && brutal) return 14;
    return _compact || (!multiline && !select) ? 14 : 16;
  }

  double get labelTracking => comic
      ? .66
      : brutal && select
      ? .35
      : 0;

  int get labelWeight {
    if (comic) return 800;
    if (select && classic) return 700;
    return (classic || ascii || brutal) && multiline || brutal && select
        ? 700
        : 500;
  }

  double get labelLineHeight {
    if (labelMetrics case final metrics?) return metrics.lineHeight;
    return _compact
        ? 20
        : comic
        ? 16.8
        : brutal && select
        ? 23.8
        : labelSize == 14
        ? 17.5
        : brutal
        ? 27.2
        : 25.6;
  }

  double get labelGap {
    if (labelMetrics case final metrics?) return metrics.gap;
    if (_compact) return 8;
    if (comic || brutal) return select ? 8 : 10;
    if (select) return classic ? 4.8 : 4;
    if (multiline) return neon ? 5.6 : 4.8;
    return neon ? 8 : 10;
  }

  double get radius => shadcn
      ? 8
      : neon
      ? 4
      : 0;
  double get borderWidth => classic || (ascii && !select)
      ? 0
      : brutal
      ? 3
      : comic
      ? 2
      : 1;
  int get ink => scenePicker ? palette.primary : palette.foreground;
  int get hint => classic && !_dark ? 0xff666666 : palette.mutedForeground;
  int get fill {
    if (shadcn) return _dark ? _alpha(palette.input, .3) : 0;
    if (ascii) return multiline ? 0 : palette.background;
    if (neon && select) return palette.background;
    return minimal ? palette.card : palette.input;
  }

  int get border {
    if (ascii || classic) return 0;
    if (neon && !select) return _dark ? 0xff707070 : 0xff858585;
    if (comic) return _dark ? 0xff767b83 : 0xff171717;
    if (brutal) return palette.border;
    if (shadcn) {
      // CSS color-mix interpolates partially transparent inputs in premultiplied sRGB.
      final share = _dark ? .72 : .60;
      final input = (palette.input >>> 24) / 255 * share;
      final alpha = input + 1 - share;
      final rgb = PaletteGenerator.blendColors(
        palette.input,
        ink,
        input / alpha,
      );
      return _alpha(rgb, alpha);
    }
    return palette.input;
  }

  int get focusBorder => _compact
      ? palette.ring
      : neon && !multiline
      ? palette.primary
      : border;
  int get ring => ascii
      ? palette.primary
      : classic
      ? ink
      : palette.ring;
  int get shadowColor => _dark ? 0xff080808 : 0xff000000;
  double get shadowOffset => !brutal
      ? 0
      : _dark
      ? 2
      : 3;
  double get focusShadowOffset => !brutal || select
      ? 0
      : _dark
      ? 3
      : 5;
  static int _alpha(int argb, double scale) =>
      (((argb >>> 24) * scale).round() << 24) | (argb & 0xffffff);
}

extension StylesheetFields on ArcaneTheme {
  FieldFace? fieldFace(
    ButtonSize size, {
    bool multiline = false,
    bool select = false,
    bool scenePicker = false,
    FieldLabelMetrics? labelMetrics,
  }) {
    assert(
      labelMetrics == null ||
          (labelMetrics.size.isFinite &&
              labelMetrics.size > 0 &&
              labelMetrics.lineHeight.isFinite &&
              labelMetrics.lineHeight > 0 &&
              labelMetrics.gap.isFinite &&
              labelMetrics.gap >= 0),
    );
    final style = controls?.buttonStyle;
    final palette = colors.roles;
    if (style == null || palette == null) return null;
    final family = switch (style) {
      ButtonStyleId.ascii => 'ArcaneMono',
      ButtonStyleId.minimalism => 'Hack',
      _ => font,
    };
    final headline = style == ButtonStyleId.neubrutalism;
    return FieldFace._(
      style,
      palette,
      family,
      headline && !select ? fonts?.heading ?? font : font,
      size,
      multiline,
      select,
      select && style == ButtonStyleId.ascii && scenePicker,
      labelMetrics,
    );
  }
}
