part of 'article.dart';

/// Keep the source and its selection in one text run, including indentation.
/// Highlight text without inserting HTML or changing what Copy returns.
final _tokens = RegExp(
  r'''//[^\n]*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|\b(?:abstract|as|async|await|break|case|catch|class|const|continue|default|do|else|enum|export|extends|factory|false|final|for|hide|if|implements|import|in|is|late|new|null|on|override|part|required|return|show|static|super|switch|this|throw|true|try|typedef|var|void|while|with|yield)\b|\b\d+(?:\.\d+)?\b''',
);

class _Code extends StatefulWidget {
  final String source, language;
  const _Code(this.source, this.language);
  @override
  State<_Code> createState() => _CodeState();
}

class _CodeState extends State<_Code> {
  Timer? timeout;
  String? status;
  Future<void> copy() async {
    final response = await context.services.call(Operation.copy, widget.source);
    if (!mounted) return;
    setState(() => status = response.ok ? 'Copied' : 'Copy failed');
    timeout?.cancel();
    timeout = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => status = null);
    });
  }

  @override
  void dispose() {
    timeout?.cancel();
    super.dispose();
  }

  Widget highlighted(OriginalChrome style) {
    final base = TextStyle(
      color: Color(style.codeInk),
      fontFamily: style.codeFont,
      fontSize: style.codeSize,
      height: style.bodyLineHeight / style.codeSize,
    );
    Text run(String value, [int? color]) => Text(
      value,
      role: TextRole.code,
      whiteSpace: WhiteSpace.preWrap,
      style: color == null ? base : base.copyWith(color: Color(color)),
    );
    final source = widget.source;
    if (widget.language != 'dart') return run(source);
    final ranges = <Widget>[];
    var offset = 0;
    for (final match in _tokens.allMatches(source)) {
      if (offset < match.start) {
        ranges.add(run(source.substring(offset, match.start)));
      }
      final value = match[0]!;
      final ink = switch (value[0]) {
        '"' || "'" => style.string,
        '/' => style.comment,
        _ when int.tryParse(value[0]) != null => style.number,
        _ => style.keyword,
      };
      ranges.add(run(value, ink));
      offset = match.end;
    }
    if (offset < source.length) ranges.add(run(source.substring(offset)));
    return RichText(style: base, children: ranges);
  }

  @override
  Widget build(BuildContext context) {
    final s = originalChrome(context.theme);
    final ascii = s.id == 'ascii';
    final brutal = s.id == 'neubrutalism';
    final button = Card(
      variant: CardVariant.ghost,
      ariaLabel: 'Copy code',
      onTap: copy,
      border: false,
      padding: const EdgeInsets.all(10),
      child: Icon.catalogue(
        status == 'Copied'
            ? ArcaneIcon.check
            : status == null
            ? ArcaneIcon.copy
            : ArcaneIcon.x,
        tint: Color(s.codeInk),
        size: IconSize.sm,
      ),
    );
    final panel = Container(
      decoration: BoxDecoration(
        color: Color(s.codeBackground),
        border: s.codeBorderWidth > 0
            ? Border.all(color: Color(s.codeBorder), width: s.codeBorderWidth)
            : null,
        borderRadius: s.codeRadius >= 8
            ? Radius.md
            : s.codeRadius > 0
            ? Radius.xs
            : Radius.none,
        boxShadow: brutal
            ? [BoxShadow(color: Color(s.codeBorder), offsetX: 5, offsetY: 5)]
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: s.codePaddingTop,
                bottom: s.codePaddingTop,
                left: s.codePadding,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: highlighted(s),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8, top: 8),
            child: button,
          ),
        ],
      ),
    );
    if (!ascii) return panel;
    Widget rule(String left, String right) {
      final ink = TextStyle(
        fontFamily: s.bodyFont,
        color: Color(s.link).withAlpha(145),
        fontSize: 16,
        height: 1,
      );
      return Row(
        children: [
          Text(left, style: ink),
          Expanded(
            child: Text(
              '─' * 250,
              style: ink,
              whiteSpace: WhiteSpace.nowrap,
              overflow: TextOverflow.clip,
            ),
          ),
          Text(right, style: ink),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [rule('╭─ ', '─╮'), panel, rule('╰', '╯')],
    );
  }
}
