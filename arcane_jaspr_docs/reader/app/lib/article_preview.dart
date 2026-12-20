part of 'article.dart';

const boxedDemo = Slot<({String layout, Widget child})>('reader.boxed-demo');

/// A live example in a theme showcase. The lab supplies its own heading,
/// component picker and reset action, and always uses the surrounding theme.
Widget showcaseDemo(
  String component, {
  required double viewportWidth,
  Key? key,
}) {
  final sample = componentDemo(component);
  final code = componentCode(component);
  if (sample == null || code == null) {
    throw ArgumentError.value(component, 'component', 'Unknown example');
  }
  return _Preview(
    component,
    sample,
    code,
    const TextStyle(),
    viewportWidth: viewportWidth,
    showcase: true,
    key: key ?? Key(component),
  );
}

extension _ComponentPreview on _ArticleState {
  Widget preview(Widget sample, String code) => _Preview(
    widget.page.component!,
    sample,
    code,
    body,
    viewportWidth: widget.viewportWidth,
    key: Key(widget.page.id),
  );
}

class _Preview extends StatefulWidget {
  final String component, code;
  final Widget sample;
  final TextStyle body;
  final double viewportWidth;
  final bool showcase;
  bool get compact => viewportWidth <= 600;
  const _Preview(
    this.component,
    this.sample,
    this.code,
    this.body, {
    required this.viewportWidth,
    this.showcase = false,
    super.key,
  });

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  ArcaneTheme? theme;
  late bool expanded = widget.showcase;
  bool showOptions = false;
  bool shared = false;
  String get sourceText =>
      shared ? widget.code : jasprCode(widget.component) ?? widget.code;
  // Allow for the widest label, select arrow and padding across themes.
  // ASCII draws its frame in an additional 12px gutter on each side.
  Widget get sourcePicker => SizedBox(
    width: ascii ? 192 : 168,
    child: ArcaneSelect(
      ariaLabel: 'Code example',
      fullWidth: true,
      options: const [
        ArcaneSelectOption(label: 'Arcane Jaspr', value: 'Arcane Jaspr'),
        ArcaneSelectOption(label: 'Arcane UI', value: 'Arcane UI'),
      ],
      value: shared ? 'Arcane UI' : 'Arcane Jaspr',
      onChanged: (value) => setState(() {
        shared = value == 'Arcane UI';
        status = null;
      }),
    ),
  );
  String? status;
  Timer? reset;

  Future<void> copy() async {
    final response = await context.services.call(Operation.copy, sourceText);
    if (!mounted) return;
    setState(() {
      status = response.ok ? 'Copied' : 'Copy failed';
      if (!response.ok) expanded = true;
    });
    reset?.cancel();
    reset = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => status = null);
    });
  }

  @override
  void dispose() {
    reset?.cancel();
    super.dispose();
  }

  Widget get selector => SizedBox(
    width: ascii ? 228 : 204,
    child: ArcaneSelect(
      ariaLabel: 'Preview theme',
      value: theme?.name ?? 'reader',
      fullWidth: true,
      options: [
        const ArcaneSelectOption(label: 'Use reader theme', value: 'reader'),
        for (final preset in ArcaneTheme.presets)
          ArcaneSelectOption(label: preset.name, value: preset.name),
      ],
      onChanged: (name) => setState(
        () => theme = ArcaneTheme.presets
            .where((t) => t.name == name)
            .firstOrNull,
      ),
    ),
  );

  OriginalChrome get style => originalChrome(context.theme);
  bool get ascii => style.id == 'ascii';
  bool get classic => style.id == 'win95';
  bool get brutal => style.id == 'neubrutalism';
  bool get comic => style.id == 'neucomic';
  bool get bold => brutal || comic;
  Color get edge {
    final line = Color(bold ? style.heading : style.tokens.border);
    return style.id == 'shadcn'
        ? line.withAlpha(
            (line.alpha * (style.tokens.isDark ? .64 : .52)).round(),
          )
        : line;
  }

  int get previewFill {
    final tokens = style.tokens;
    return style.id == 'shadcn'
        ? PaletteGenerator.blendColors(tokens.card, tokens.background, .96)
        : tokens.card;
  }

  Color get cyan => Color(style.tokens.primary);
  Color get violet => Color(style.tokens.accentForeground);
  Color get quiet => Color(bold ? style.heading : style.tokens.mutedForeground);
  TextStyle get label => widget.body.copyWith(
    fontSize: 14,
    height: ascii
        ? 1.55
        : brutal
        ? 1.7
        : comic
        ? 1.5
        : 1.6,
    fontFamily: brutal ? style.headingFont : style.bodyFont,
    fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
    color: Color(style.tokens.foreground),
  );

  Widget glyph(String value, Color color, {double size = 14}) => Text(
    value,
    whiteSpace: WhiteSpace.pre,
    selectable: false,
    excludeSemantics: true,
    style: label.copyWith(color: color, fontSize: size, height: 1),
  );

  Widget get rule => Expanded(child: asciiRule(style));

  // Win95 uses a raised panel with recessed sample and source surfaces.
  Widget bevel(Widget child, {bool raised = false}) {
    final light = Color(style.tokens.isDark ? 0xff888888 : 0xffffffff);
    final shade = Color(style.border);
    const black = Color(0xff000000);
    final soft = Color(style.tokens.isDark ? 0xff585858 : 0xffdfdfdf);
    final colors = raised
        ? [light, black, soft, shade]
        : [shade, light, black, soft];
    Widget band(Color color) => Container(
      width: double.infinity,
      height: double.infinity,
      color: color,
    );
    return Stack(
      children: [
        child,
        for (final d in [0.0, 1.0]) ...[
          Positioned(
            left: d,
            right: d,
            top: d,
            height: 1,
            child: band(colors[d.toInt() * 2]),
          ),
          Positioned(
            left: d,
            top: d,
            bottom: d,
            width: 1,
            child: band(colors[d.toInt() * 2]),
          ),
          Positioned(
            left: d,
            right: d,
            bottom: d,
            height: 1,
            child: band(colors[d.toInt() * 2 + 1]),
          ),
          Positioned(
            right: d,
            top: d,
            bottom: d,
            width: 1,
            child: band(colors[d.toInt() * 2 + 1]),
          ),
        ],
      ],
    );
  }

  BoxDecoration frame(Color background) => BoxDecoration(
    color: background,
    border: classic ? null : Border.all(color: edge, width: brutal ? 3 : 1),
    borderRadius: style.id == 'neon' ? Radius.none : Radius.md,
    boxShadow: brutal ? [BoxShadow(color: edge, offsetX: 5, offsetY: 5)] : null,
  );

  Widget asciiStage(Widget sample, Color background) {
    // The source checks the 46rem content box after subtracting frame padding.
    final motifWidth = (46 + (widget.compact ? 1.4 : 2.0)) * 16;
    final inset = widget.compact ? 27.2 : 32.0;
    final horizontal = widget.compact && widget.component == 'button-group'
        ? 12.0
        : widget.compact
        ? 22.4
        : 32.0;
    // Leave the opposite end of the stage free for the popup.
    final alignment = switch (widget.component) {
      'navigation-menu' => Alignment.topCenter,
      'hover-card' => Alignment.bottomCenter,
      _ => Alignment.center,
    };
    const arc = '⠙⠷⣄⡀    ·\n ⠈⠙⠳⣄\n +  ⠈⠳⡄\n     ⠈⢧⡀\n  ·   ⠈⠃';
    const pulse = '⠙⠷⣄⡀    +\n ⠈⠙⠳⣄\n ·  ⠈⠳⡄\n     ⠈⢧⡀\n  ✦   ⠈⠃';
    return LayoutBuilder(
      builder: (_, bounds) => Container(
        color: background,
        child: AsciiFrame(
          style: AsciiFrameStyle.dotted,
          palette: style.tokens,
          horizontalPadding: 0,
          motif: bounds.maxWidth >= motifWidth * bounds.textScale ? arc : null,
          alternateMotif: bounds.maxWidth >= motifWidth * bounds.textScale
              ? pulse
              : null,
          child: Container(
            key: const Key('ascii-sample'),
            constraints: const BoxConstraints(minHeight: 256),
            padding: EdgeInsets.fromLTRB(
              horizontal,
              alignment == Alignment.topCenter ? 48 : inset,
              horizontal,
              alignment == Alignment.bottomCenter ? 48 : inset,
            ),
            alignment: alignment,
            child: sample,
          ),
        ),
      ),
    );
  }

  // Reserve space for the widest row and its shadow on narrow phones.
  // The alignment toggles are wider than Back and Continue in NeuComic.
  bool get grouped =>
      widget.component == 'button-group' || widget.component == 'toggle-group';

  double get actionInset {
    final row = brutal
        ? 248.0
        : widget.component == 'toggle-group'
        ? 256.0
        : 218.0;
    final borders = brutal ? 6.0 : 2.0;
    return (widget.viewportWidth - row) / 2 - 16 - borders;
  }

  Widget stage() {
    final reader = ArcaneThemeProvider.of(context);
    final brightness = reader?.brightness ?? Brightness.light;
    final id = theme?.name.toLowerCase();
    final original = originalStyles.where((s) => s.id == id).firstOrNull;
    // The selector keeps the stable preset names, including Knowledge base,
    // which has no equivalent stylesheet in the Jaspr docs.
    final selected = original?.themeFor(brightness == Brightness.dark) ?? theme;
    // The original stage lets layout examples take the available width.
    // Only Shadcn and Minimalism
    // stretch tables and pagination across the entire sample.
    final maxWidth = switch (widget.component) {
      'accordion' ||
      'alert' ||
      'aspect-ratio' ||
      'carousel' ||
      'combobox' ||
      'field' ||
      'resizable' ||
      'separator' ||
      'skeleton' ||
      'slider' ||
      'tabs' ||
      'textarea' => double.infinity,
      'table' || 'data-table' || 'pagination' =>
        switch ((selected ?? reader?.theme)?.controls?.buttonStyle) {
          ButtonStyleId.minimalism || ButtonStyleId.shadcn => double.infinity,
          null => 600.0,
          _ => null,
        },
      // Let the host measure the stage again when a narrow month expands.
      'calendar' => switch ((selected ?? reader?.theme)
          ?.controls
          ?.buttonStyle) {
        ButtonStyleId.ascii => 384.0,
        ButtonStyleId.win95 => brightness == Brightness.dark ? 288.0 : 290.8125,
        null => null,
        _ => 320.0,
      },
      'chart' => switch ((selected ?? reader?.theme)?.controls?.buttonStyle) {
        ButtonStyleId.minimalism || ButtonStyleId.shadcn => double.infinity,
        ButtonStyleId.ascii || null => 448.0,
        _ => null,
      },
      'radio-group' => switch ((selected ?? reader?.theme)
          ?.controls
          ?.buttonStyle) {
        ButtonStyleId.neucomic || ButtonStyleId.neubrutalism => double.infinity,
        _ => null,
      },
      'checkbox' ||
      'switch' ||
      'progress' ||
      'context-menu' ||
      'dropdown-menu' => 420.0,
      'date-picker' => 320.0,
      // The concept and style pages use a full-width demo up to the
      // max-width declared by their original ArcaneBox.
      'spacing' => 420.0,
      'aliases' || 'effects' => 460.0,
      'theming' || 'typography-styles' => 500.0,
      'display' || 'styling' || 'tokens' => 520.0,
      _ => null,
    };
    final fullWidth = maxWidth != null;
    // The original sample box has 24px of padding even for intrinsic
    // controls. The two illustrated themes add a 20px outer frame.
    final inset = bold ? 44.0 : 24.0;
    // On small phones give the chart labels and all seven weekdays room
    // inside the frame before falling back to scrolling.
    const native = bool.fromEnvironment('dart.library.ui');
    final webCalendar = !native && !ascii && widget.component == 'calendar';
    final calendarBreakpoint = bold ? 396 : (classic ? 328 : 360);
    double fit(double breakpoint, double minimum) =>
        (inset - (breakpoint - widget.viewportWidth) / 2).clamp(minimum, inset);
    final horizontal = switch (widget.component) {
      // Intrinsic rows can extend into the sample padding. The available
      // column can be narrow even on tablets with both rails visible.
      'button-group' || 'toggle-group' when bold => 1.0,
      'button-group' || 'toggle-group' when !classic => 6.0,
      'breadcrumb' when bold => 6.0,
      'input-otp' when style.id == 'minimalism' || style.id == 'shadcn' => 6.0,
      'switch' when brutal => fit(364, 22),
      'chart'
          when !native && (style.id == 'minimalism' || style.id == 'shadcn') =>
        inset,
      'chart' => fit(375, 12),
      'data-table' when style.id == 'neon' && !native => 2.0,
      'calendar' when !webCalendar => fit(calendarBreakpoint.toDouble(), 4),
      _ => inset,
    };
    // These demos nest actions inside a second padded surface. A centered
    // action can use its inset, while stretched actions must stay aligned.
    final layout = switch (widget.component) {
      'spacing' || 'effects' => 'stretch',
      'styling' => 'center',
      'progress' => 'progress',
      'resizable' || 'switch' || 'alert' => widget.component,
      'empty' => 'empty',
      _ => null,
    };
    final padded = native && !ascii
        ? paddedActionDemo(widget.sample, inset)
        : null;
    final card = Card(
      fillWidth: fullWidth,
      // List controls paint on the closest surface, above the frame.
      variant: CardVariant.ghost,
      border: false,
      padding: EdgeInsets.zero,
      child: layout == null
          ? padded ?? widget.sample
          : PlatformSlot(boxedDemo, (
              layout: layout,
              child: widget.sample,
            ), fallback: padded ?? widget.sample),
    );
    final sample = maxWidth != null && maxWidth.isFinite
        ? Container(
            width: double.infinity,
            constraints: BoxConstraints(maxWidth: maxWidth),
            // On web, preserve the original month header measure even if
            // the week must expand into the stage padding on a small phone.
            child: webCalendar
                ? PlatformSlot(boxedDemo, (
                    layout: 'calendar',
                    child: card,
                  ), fallback: card)
                : card,
          )
        : card;
    return ArcaneThemeProvider(
      key: const Key('component-stage'),
      theme: selected ?? reader?.theme ?? ArcaneTheme.shadcn,
      brightness: brightness,
      highContrast: reader?.highContrast ?? false,
      reduceMotion: reader?.reduceMotion ?? false,
      child: Builder(
        builder: (inner) {
          final background = Color(
            theme == null
                ? classic
                      ? style.sidebar
                      : previewFill
                : inner.theme.colors.surface,
          );
          if (ascii) return asciiStage(sample, background);
          // The measured stage includes a one-pixel border on each side
          // of the lab's 320px (desktop) or 360px (phone) sample area.
          Widget box(double side) => Container(
            constraints: BoxConstraints(
              minHeight: widget.showcase && style.id == 'minimalism'
                  ? (widget.viewportWidth <= 720 ? 362 : 322)
                  : bold
                  ? (widget.viewportWidth * .28).clamp(220.0, 360.0)
                  : classic
                  ? 180
                  : 182,
            ),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(
              horizontal: side,
              vertical: padded == null ? inset : 0,
            ),
            decoration: frame(background),
            child: sample,
          );
          if (native && widget.component == 'calendar' && brutal) {
            // A week needs seven 24px cells, six 4px gaps and 30px of
            // calendar chrome. Allow for the two 3px stage borders too.
            return LayoutBuilder(
              builder: (_, bounds) =>
                  box(((bounds.maxWidth - 228) / 2).clamp(4.0, horizontal)),
            );
          }
          final stage = box(horizontal);
          return classic ? bevel(stage) : stage;
        },
      ),
    );
  }

  double get barHeight => classic ? 46 : 44;

  Widget codeBar() {
    Widget action(String name, String caption, VoidCallback tap) => Card(
      variant: CardVariant.ghost,
      border: false,
      ariaLabel: name,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      onTap: tap,
      child: Container(
        constraints: BoxConstraints(minHeight: barHeight),
        alignment: Alignment.center,
        // A single label shrink-wraps inside the action. An aligned row
        // would take all the available width and push Copy onto a new line.
        child: Text(caption, style: label, selectable: false),
      ),
    );
    if (ascii) {
      final toggle = expanded ? 'Hide code' : 'View code';
      final caption = status ?? 'Copy';
      return LayoutBuilder(
        builder: (_, bounds) {
          // Both actions and the frame corner fit at 320px. Fall back to
          // plain captions only when text scaling leaves too few cells.
          final room = bounds.maxWidth / math.max(1, bounds.textScale);
          final framed = room >= 246 + (caption.length - 4) * 8.43;
          Widget button(String name, bool export, VoidCallback tap) {
            Widget face(bool active) => Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5.9,
                children: [
                  if (framed && !export) glyph(expanded ? '[−]' : '[+]', cyan),
                  if (framed && export) ...[
                    glyph('[', violet),
                    SizedBox(
                      width: 16,
                      child: Center(
                        child: glyph(
                          status == 'Copied' ? '✓' : '▣',
                          active ? violet : Color(style.tokens.foreground),
                        ),
                      ),
                    ),
                  ],
                  Text(
                    export ? caption : toggle,
                    style: label.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: active ? violet : Color(style.tokens.foreground),
                    ),
                    selectable: false,
                  ),
                  if (framed && export) glyph(']', violet),
                ],
              ),
            );
            return Card.ghost(
              ariaLabel: name,
              padding: const EdgeInsets.symmetric(horizontal: 2.95),
              onTap: tap,
              feedbackChild: () => face(true),
              child: face(false),
            );
          }

          final disclosure = button(
            toggle,
            false,
            () => setState(() => expanded = !expanded),
          );
          final clipboard = button('Copy code', true, copy);
          if (!framed) {
            // At large text sizes, even plain captions can outgrow one row
            // when the clipboard reports an error.
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [disclosure, clipboard],
            );
          }
          return Row(
            spacing: 8.29,
            children: [
              glyph('╭─', cyan, size: 13.76),
              disclosure,
              rule,
              clipboard,
            ],
          );
        },
      );
    }
    final copyButton = action('Copy code', status ?? 'Copy', copy);
    return LayoutBuilder(
      builder: (_, bounds) {
        final narrow = bounds.maxWidth < 540;
        final bar = Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Text('Code', style: label.copyWith(color: quiet)),
            if (narrow)
              action(
                'Preview options',
                showOptions ? 'Hide options' : 'Options',
                () => setState(() => showOptions = !showOptions),
              )
            else ...[
              selector,
              sourcePicker,
            ],
            copyButton,
          ],
        );
        if (!narrow || !showOptions) return bar;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            bar,
            Wrap(spacing: 8, runSpacing: 8, children: [selector, sourcePicker]),
          ],
        );
      },
    );
  }

  Widget source() {
    final codeStyle = TextStyle(
      fontFamily: style.codeFont,
      fontFamilyFallback: _codeFallback(style),
      color: Color(style.tokens.foreground),
      fontSize: ascii ? 14.08 : 13,
      height: ascii ? 1.6 : 1.65,
    );
    final text = Text(
      sourceText,
      role: TextRole.code,
      whiteSpace: WhiteSpace.pre,
      style: codeStyle,
    );
    final code = Container(
      color: Color(classic ? style.sidebar : style.tokens.card),
      padding: ascii
          ? EdgeInsets.symmetric(
              vertical: 12,
              horizontal: widget.compact ? 9.6 : 22.4,
            )
          : null,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ascii
            ? Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 17,
                children: [
                  Text(
                    List.generate(
                      sourceText.split('\n').length,
                      (i) => '${i + 1}'.padLeft(2, '0'),
                    ).join('\n'),
                    style: codeStyle.copyWith(color: quiet),
                    whiteSpace: WhiteSpace.pre,
                    selectable: false,
                  ),
                  text,
                ],
              )
            // Keep the code out of an inline text baseline on the web.
            // The horizontal viewport has no bounded width to stretch to.
            : Container(
                // The original pre scrolls the leading inset with the text.
                // Its trailing inset does not extend the scroll range.
                padding: const bool.fromEnvironment('dart.library.ui')
                    ? const EdgeInsets.all(16)
                    : const EdgeInsets.fromLTRB(16, 16, 0, 16),
                // Flutter rounds each line to a logical pixel. Reserve the
                // fractional leading so long samples keep their full height.
                // The browser already lays out each line at its own subpixel
                // precision. An extra minimum would move the next heading.
                constraints: const bool.fromEnvironment('dart.library.ui')
                    ? BoxConstraints(
                        minHeight: sourceText.split('\n').length * 13 * 1.65,
                      )
                    : null,
                alignment: Alignment.centerLeft,
                child: text,
              ),
      ),
    );
    return classic ? bevel(code) : code;
  }

  Widget labPanel() {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        stage(),
        const SizedBox(height: 16),
        if (ascii)
          codeBar()
        else ...[
          Text('Code', style: label.copyWith(color: quiet)),
          const SizedBox(height: 16),
          Container(height: 1, color: edge),
        ],
        if (!ascii || expanded) ...[
          source(),
          if (ascii) asciiRule(style, prefix: '╰'),
        ],
      ],
    );
    if (ascii) return content;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: frame(Color(previewFill)),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.showcase) return labPanel();
    final title = 'Component: ${widget.component}';
    final kicker = Text(
      classic ? 'Live Demo' : 'LIVE DEMO',
      style: label.copyWith(
        color: quiet,
        letterSpacing: classic ? 0 : 1.04,
        fontSize: 13,
      ),
    );
    const inset = 20.0;
    final outerInset = grouped && bold
        ? (actionInset - 6).clamp(8.0, inset)
        : inset;
    // Win95 selects are 46px tall. Other action rows have 44px tap targets.
    final codeGap = (32 + 14 * label.height! - barHeight) / 2;
    final panel = Container(
      padding: EdgeInsets.all(
        ascii || style.id == 'neon'
            ? 0
            : classic
            ? 10
            : bold
            ? 0
            : 24,
      ),
      decoration: ascii || style.id == 'neon'
          ? null
          : frame(Color(previewFill)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ascii)
            Row(
              spacing: 8,
              children: [
                glyph(
                  widget.compact ? '✦' : '▁▃▅▇▅▃▁',
                  Color(style.tokens.success),
                ),
                // The browser flex row can shrink the rule to zero for a
                // long label. Constrain the native label explicitly instead.
                if (widget.compact &&
                    const bool.fromEnvironment('dart.library.ui'))
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(title, style: label),
                    ),
                  )
                else ...[
                  Text(title, style: label),
                  rule,
                ],
              ],
            )
          else if (bold)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                // Close the floating top edge without moving the label or
                // the example below it. The panel supplies the left edge.
                margin: EdgeInsets.only(top: comic ? 12 : 11),
                color: edge,
                padding: EdgeInsets.only(
                  top: brutal ? 3 : 1,
                  right: brutal ? 3 : 1,
                  bottom: brutal ? 3 : 1,
                ),
                child: Container(
                  color: Color(style.tokens.card),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    color: Color(style.tokens.primary).withAlpha(61),
                    // The original inline-flex label sizes to its own line.
                    child: Wrap(children: [kicker]),
                  ),
                ),
              ),
            )
          else
            kicker,
          SizedBox(
            height: ascii
                ? 7.2
                : bold
                ? 16
                : 12,
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: bold ? outerInset : 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!ascii) ...[
                  Text(
                    title,
                    style: widget.body.copyWith(
                      fontSize: 16,
                      height: label.height,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Preview + Code', style: label),
                  const SizedBox(height: 8),
                ],
                stage(),
                SizedBox(height: ascii ? (expanded ? 20 : 6.4) : codeGap),
                codeBar(),
                if (!ascii || expanded) ...[
                  if (ascii)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [selector, sourcePicker],
                    )
                  else ...[
                    SizedBox(height: codeGap),
                    if (!classic)
                      Container(height: brutal ? 3 : 1, color: edge),
                  ],
                  source(),
                  if (ascii) asciiRule(style, prefix: '╰'),
                ],
                if (bold) SizedBox(height: inset),
              ],
            ),
          ),
        ],
      ),
    );
    return classic ? bevel(panel, raised: true) : panel;
  }
}
