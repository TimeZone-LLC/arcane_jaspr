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
  String? status;
  Timer? reset;

  Future<void> copy() async {
    final response = await context.services.call(Operation.copy, widget.code);
    if (!mounted) return;
    setState(() => status = response.ok ? 'Copied' : 'Copy failed');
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

  Widget stage(OriginalChrome style) {
    final reader = ArcaneThemeProvider.of(context);
    final ascii = style.id == 'ascii';
    return ArcaneThemeProvider(
      key: const Key('component-stage'),
      theme: theme ?? reader?.theme ?? ArcaneTheme.shadcn,
      brightness: reader?.brightness ?? Brightness.light,
      highContrast: reader?.highContrast ?? false,
      reduceMotion: reader?.reduceMotion ?? false,
      child: Builder(
        builder: (inner) => Container(
          constraints: BoxConstraints(minHeight: ascii ? 240 : 182),
          alignment: Alignment.center,
          padding: EdgeInsets.all(widget.compact ? 8 : 20),
          decoration: BoxDecoration(
            color: Color(inner.theme.colors.surface),
            border: Border.all(
              color: ascii
                  ? Color(style.link).withAlpha(150)
                  : Color(inner.theme.borderColor),
              dashed: ascii,
            ),
            borderRadius: ascii ? Radius.xs : Radius.md,
          ),
          // List controls paint on the closest surface. Give them a local
          // surface above the preview background and its dashed frame.
          child: Card(
            variant: CardVariant.ghost,
            border: false,
            padding: EdgeInsets.zero,
            child: widget.sample,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = originalChrome(context.theme);
    final ascii = style.id == 'ascii';
    final classic = style.id == 'win95';
    final muted = Color(style.tokens.mutedForeground);
    final label = widget.body.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      height: 1.5,
    );
    final title = 'Component: ${widget.component}';
    final rule = Expanded(
      child: Container(height: 1, color: Color(style.link).withAlpha(115)),
    );
    Widget action(String name, String text, VoidCallback onTap) => Card(
      variant: CardVariant.ghost,
      border: false,
      ariaLabel: name,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      onTap: onTap,
      child: Text(text, style: label, selectable: false),
    );
    final copyButton = action(
      'Copy code',
      ascii && !widget.compact ? '[ ▣ ${status ?? 'Copy'} ]' : status ?? 'Copy',
      copy,
    );
    final toggle = expanded ? 'Hide code' : 'View code';
    return Container(
      padding: EdgeInsets.all(
        ascii
            ? 0
            : classic || widget.compact
            ? 8
            : 24,
      ),
      decoration: ascii
          ? null
          : BoxDecoration(
              border: Border.all(color: Color(style.tokens.border)),
              color: Color(style.tokens.card),
              borderRadius: Radius.md,
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ascii)
            Row(
              spacing: 8,
              children: [
                if (!widget.compact)
                  Text(
                    '▂▄▆█▆▄▂',
                    style: label.copyWith(color: Color(style.tokens.success)),
                  ),
                Flexible(child: Text(title, style: label)),
                rule,
              ],
            )
          else
            Text(
              classic ? 'Live Demo' : 'LIVE DEMO',
              style: label.copyWith(
                color: muted,
                letterSpacing: classic ? 0 : 1,
                fontSize: 13,
              ),
            ),
          const SizedBox(height: 12),
          if (!ascii) ...[
            Text(title, style: widget.body),
            const SizedBox(height: 16),
            Text('Preview + Code', style: label),
            const SizedBox(height: 8),
          ],
          stage(style),
          const SizedBox(height: 16),
          if (ascii)
            Row(
              spacing: 8,
              children: [
                action(
                  toggle,
                  widget.compact
                      ? toggle
                      : '╭─ [${expanded ? '−' : '+'}] $toggle',
                  () => setState(() => expanded = !expanded),
                ),
                rule,
                copyButton,
              ],
            )
          else
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text('Code', style: label.copyWith(color: muted)),
                selector,
                copyButton,
              ],
            ),
          if (ascii && expanded)
            Align(alignment: Alignment.centerLeft, child: selector),
          if (!ascii || expanded) ...[
            const SizedBox(height: 12),
            Container(height: 1, color: Color(style.tokens.border)),
            Padding(
              padding: EdgeInsets.all(widget.compact ? 8 : 16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  widget.code,
                  role: TextRole.code,
                  whiteSpace: WhiteSpace.pre,
                  style: TextStyle(
                    fontFamily: style.codeFont,
                    color: Color(style.tokens.foreground),
                    fontSize: 13,
                    height: 1.65,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
