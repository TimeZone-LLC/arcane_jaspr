part of 'article.dart';

extension _ComponentPreview on _ArticleState {
  Widget preview(Widget sample, String code) => _Preview(
    widget.page.component!,
    sample,
    code,
    body,
    compact: widget.viewportWidth < 420,
    key: Key(widget.page.id),
  );
}

class _Preview extends StatefulWidget {
  final String component, code;
  final Widget sample;
  final TextStyle body;
  final bool compact;
  const _Preview(
    this.component,
    this.sample,
    this.code,
    this.body, {
    required this.compact,
    super.key,
  });

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  ArcaneTheme? theme;
  bool expanded = false;
  bool shared = false;
  String get sourceText =>
      shared ? widget.code : jasprCode(widget.component) ?? widget.code;
  Widget get sourcePicker => SizedBox(
    width: 142,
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
    width: 166,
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
    style: label.copyWith(color: color, fontSize: size, height: 1),
  );

  // Keep the 16px rule out of the enclosing text line so the label
  // determines the height of the preview header.
  Widget get rule => Expanded(
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        '┄' * 160,
        selectable: false,
        whiteSpace: WhiteSpace.nowrap,
        overflow: TextOverflow.clip,
        style: label.copyWith(
          color: cyan.withAlpha(145),
          fontSize: 16,
          height: 1,
          fontWeight: FontWeight.w400,
        ),
      ),
    ),
  );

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
    final ink = cyan.withAlpha(145);
    final amber = Color(style.tokens.warning);
    final (art, color) = switch (widget.component) {
      'progress' || 'slider' => (
        '        ⣀\n ⢀⣴⡀  ⣰⠋\n⣠⠋ ⠙⢦⡴⠃\n·  ·  ·',
        Color(style.tokens.success),
      ),
      'checkbox' ||
      'radio-group' ||
      'switch' ||
      'select' ||
      'input' ||
      'input-otp' => (' 1   +  ·\n 0   :\n ·  1   0\n    ·   :', cyan),
      'calendar' ||
      'tabs' ||
      'breadcrumb' ||
      'menubar' => ('╭─┬─╮  ·\n│ + ╰──○\n╰─┼──╮\n  ·  ◇', amber),
      _ => ('⠙⠷⣄⡀    ·\n ⠈⠙⠳⣄\n +  ⠈⠳⡄\n     ⠈⢧⡀\n  ·   ⠈⠃', violet),
    };
    Widget motif(String value, Color ink) => Text(
      value,
      selectable: false,
      whiteSpace: WhiteSpace.pre,
      style: widget.body.copyWith(
        color: ink.withAlpha(143),
        fontSize: 12.8,
        height: 1.5,
      ),
    );
    return LayoutBuilder(
      builder: (_, bounds) => Stack(
        children: [
          Positioned.fill(
            left: 5,
            right: 5,
            top: 8,
            bottom: 8,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                color: background,
                border: Border.all(color: ink, dashed: true),
              ),
            ),
          ),
          Positioned(
            left: 5,
            top: 0,
            child: Container(
              color: background,
              child: glyph('╭── ✧ ', ink, size: 16),
            ),
          ),
          Positioned(
            left: 5,
            bottom: 0,
            child: Container(
              color: background,
              child: glyph('╰── +', ink, size: 16),
            ),
          ),
          Positioned(top: 80, right: 0, child: glyph('✦', amber)),
          if (bounds.maxWidth >= 768) ...[
            Positioned(left: 24, top: 24, child: motif(art, color)),
            Positioned(
              right: 24,
              bottom: 24,
              child: motif(
                '  ⠰⣄  ✦\n   ⠙⢦⡀\n    ⠈⠳⡄ ·\n      ⠙⢦⡀\n +     ⠈⠳⣄',
                cyan,
              ),
            ),
          ],
          // Keep the interactive surface above the decorative corners.
          Container(
            key: const Key('ascii-sample'),
            constraints: const BoxConstraints(minHeight: 256),
            padding: EdgeInsets.all(widget.compact ? 12 : 32),
            alignment: Alignment.center,
            child: sample,
          ),
        ],
      ),
    );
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
      // The ASCII month needs its own width before the host measures it.
      'calendar'
          when (selected ?? reader?.theme)?.controls?.buttonStyle ==
              ButtonStyleId.ascii =>
        384.0,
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
      _ => null,
    };
    final fullWidth = maxWidth != null;
    // The original sample box has 24px of padding even for intrinsic
    // controls. The two illustrated themes add a 20px outer frame.
    final inset = widget.compact
        ? 8.0
        : bold
        ? 44.0
        : 24.0;
    final card = Card(
      fillWidth: fullWidth,
      // List controls paint on the closest surface, above the frame.
      variant: CardVariant.ghost,
      border: false,
      padding: EdgeInsets.zero,
      child: widget.sample,
    );
    final sample = maxWidth != null && maxWidth.isFinite
        ? Container(
            width: double.infinity,
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: card,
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
          final box = Container(
            constraints: BoxConstraints(
              minHeight: bold
                  ? 360
                  : classic
                  ? 180
                  : 182,
            ),
            alignment: Alignment.center,
            padding: EdgeInsets.all(inset),
            decoration: frame(background),
            child: sample,
          );
          return classic ? bevel(box) : box;
        },
      ),
    );
  }

  Widget codeBar() {
    Widget action(String name, List<Widget> content, VoidCallback tap) => Card(
      variant: CardVariant.ghost,
      border: false,
      ariaLabel: name,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      onTap: tap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: EdgeInsets.symmetric(vertical: (44 - 14 * label.height!) / 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: content,
        ),
      ),
    );
    final copyButton = action('Copy code', [
      if (ascii && !widget.compact) glyph('[', violet),
      Text(
        '${ascii && !widget.compact ? '▣ ' : ''}${status ?? 'Copy'}',
        style: label,
        selectable: false,
      ),
      if (ascii && !widget.compact) glyph(']', violet),
    ], copy);
    if (ascii) {
      final toggle = expanded ? 'Hide code' : 'View code';
      return Row(
        spacing: 8,
        children: [
          if (!widget.compact) glyph('╭─', cyan),
          action(toggle, [
            if (!widget.compact) glyph(expanded ? '[−]' : '[+]', cyan),
            Text(toggle, style: label, selectable: false),
          ], () => setState(() => expanded = !expanded)),
          rule,
          copyButton,
        ],
      );
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Text('Code', style: label.copyWith(color: quiet)),
        selector,
        sourcePicker,
        copyButton,
      ],
    );
  }

  Widget source() {
    final codeStyle = TextStyle(
      fontFamily: style.codeFont,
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
      padding: EdgeInsets.symmetric(
        vertical: ascii ? 12 : 16,
        horizontal: widget.compact
            ? 8
            : ascii
            ? 22
            : 16,
      ),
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
            : text,
      ),
    );
    return classic ? bevel(code) : code;
  }

  @override
  Widget build(BuildContext context) {
    final title = 'Component: ${widget.component}';
    final kicker = Text(
      classic ? 'Live Demo' : 'LIVE DEMO',
      style: label.copyWith(
        color: quiet,
        letterSpacing: classic ? 0 : 1.04,
        fontSize: 13,
      ),
    );
    final inset = widget.compact
        ? 8.0
        : bold
        ? 20.0
        : 0.0;
    // Center a 44px action row in the original label's 16px vertical margins.
    final codeGap = (32 + 14 * label.height! - 44) / 2;
    final panel = Container(
      padding: EdgeInsets.all(
        ascii || style.id == 'neon'
            ? 0
            : classic
            ? 10
            : bold
            ? 0
            : widget.compact
            ? 8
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
                if (widget.compact)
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
                margin: EdgeInsets.only(top: comic ? 13 : 14),
                color: edge,
                padding: EdgeInsets.only(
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
            padding: EdgeInsets.symmetric(horizontal: bold ? inset : 0),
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
                SizedBox(
                  height: ascii ? (expanded ? 20 : 6) : codeGap.ceilToDouble(),
                ),
                codeBar(),
                if (!ascii || expanded) ...[
                  if (ascii)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [selector, sourcePicker],
                    )
                  else ...[
                    SizedBox(height: codeGap.floorToDouble()),
                    if (!classic)
                      Container(height: brutal ? 3 : 1, color: edge),
                  ],
                  source(),
                  if (ascii) Row(children: [glyph('╰', cyan), rule]),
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
