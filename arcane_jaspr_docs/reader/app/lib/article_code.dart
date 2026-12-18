part of 'article.dart';

// Match strings and comments before identifiers inside them. Every pattern
// is noncapturing so each outer capture corresponds to exactly one role.
enum _Ink {
  plain,
  comment,
  string,
  number,
  keyword,
  title,
  builtIn,
  variable,
  parameters,
  key,
  literal,
  tag,
  script,
}

class _Grammar {
  final List<_Ink> roles;
  final RegExp pattern;
  _Grammar(Map<_Ink, String> rules)
    : roles = rules.keys.toList(),
      pattern = RegExp(
        rules.values.map((r) => '($r)').join('|'),
        multiLine: true,
      );

  _Ink role(RegExpMatch match) {
    for (var i = 0; i < roles.length; i++) {
      if (match[i + 1] != null) return roles[i];
    }
    return _Ink.plain;
  }
}

const _quoted = r'''(?:"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')''';
const _comment = r'//[^\n]*|/\*[\s\S]*?\*/';
const _number = r'\b(?:0[xX][\da-fA-F]+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)\b';
const _call = r'\b[A-Za-z_$][\w$]*(?=\s*\()';

final _dart = _Grammar({
  _Ink.comment: _comment,
  _Ink.string: _quoted,
  _Ink.plain: r'@\w+',
  _Ink.keyword: r'\b(?:abstract|as|async|await|break|case|catch|class|const|continue|default|do|else|enum|export|extends|factory|false|final|for|hide|if|implements|import|in|is|late|new|null|on|part|required|return|show|static|super|switch|this|throw|true|try|typedef|var|void|while|with|yield)\b',
  _Ink.number: _number,
  _Ink.title: r'\b[A-Z]\w*\b|' + _call,
});

final _javascript = _Grammar({
  _Ink.plain: r'(?<=[(=,])/(?:\\.|[^/\\\n])+/[dgimsuvy]*',
  _Ink.comment: _comment,
  _Ink.string: _quoted + r'|`(?:\\.|[^`\\])*`',
  _Ink.keyword: r'\b(?:async|await|break|case|catch|class|const|continue|default|delete|do|else|export|extends|finally|for|from|function|if|import|in|instanceof|let|new|of|return|switch|throw|try|typeof|var|void|while|yield)\b',
  _Ink.literal: r'\b(?:true|false|null|undefined)\b',
  _Ink.parameters:
      r'(?<=\bfunction[ \t]*[\w$]*\()[\w$]+(?:[ \t]*,[ \t]*[\w$]+)*(?=\))',
  _Ink.variable: r'\b(?:console|window|document|this|super)\b',
  _Ink.key: r'\b\w+(?=\s*:)',
  _Ink.number: _number,
  _Ink.title: r'(?<!\.)\b[A-Z]\w*\b|=>|' + _call,
});

final _json = _Grammar({
  _Ink.comment: _comment,
  _Ink.key: '(?:$_quoted|[a-zA-Z_][\\w-]*)(?=\\s*:)',
  _Ink.string: _quoted,
  _Ink.keyword: r'\b(?:true|false|null)\b',
  _Ink.number: _number,
});

final _yaml = _Grammar({
  _Ink.comment: r'#[^\n]*',
  _Ink.plain: r'(?:---|\.\.\.|-)(?=\s|$)',
  _Ink.key:
      '(?:$_quoted|'
      r'[\w.-]+):(?=\s|$)',
  _Ink.literal: r'\b(?:true|false|null)\b(?=[\s,\]}]|$)',
  _Ink.number: r'[+-]?\d+(?:-\d\d-\d\d|\.\d+)?(?=[\s,\]}]|$)',
  _Ink.string: _quoted + r'|[^\s,\[\]{}]+',
});

final _shell = _Grammar({
  _Ink.comment: r'#[^\n]*',
  _Ink.string: _quoted,
  _Ink.variable: r'\$(?:\w+|\{[^}\n]+\})',
  _Ink.keyword:
      r'\b(?:if|then|else|elif|fi|for|in|do|done|case|esac|while|function)\b',
  _Ink.builtIn:
      r'\b(?:cd|echo|exit|export|printf|pwd|read|set|source|test|unset)\b',
});

final _css = _Grammar({
  _Ink.comment: r'/\*[\s\S]*?\*/',
  _Ink.string: _quoted,
  _Ink.builtIn: _call,
  _Ink.key: r'^--[\w-]+',
  _Ink.number: _number,
});

// Markdown examples use the same tag and attribute syntax as HTML.
const _markup = {
  _Ink.comment: r'<!--[\s\S]*?-->',
  _Ink.script: r'(?<=<script>)[\s\S]+?(?=</script>)',
  _Ink.tag: r'(?<=<|</)[a-zA-Z][\w.:-]*',
  _Ink.key: r'[\w:-]+(?=\s*=)',
  _Ink.string: '(?<==)(?:$_quoted|\\{[^}\\n]*\\})',
};
final _html = _Grammar(_markup);
final _markdown = _Grammar({
  _Ink.plain: r'^ {4}[^\n]*(?:\n[^\n]+)*|```[\s\S]*?```|`[^`\n]*`',
  ..._markup,
});

_Grammar? _grammar(String language) => switch (language.toLowerCase()) {
  'dart' => _dart,
  'javascript' || 'js' => _javascript,
  'json' || 'json5' => _json,
  'yaml' || 'yml' => _yaml,
  'bash' || 'shell' || 'sh' => _shell,
  'css' => _css,
  'html' || 'xml' => _html,
  'markdown' || 'md' => _markdown,
  _ => null,
};

/// Build one selectable source run without adding HTML or changing whitespace.
RichText highlightArticleCode(
  String source,
  String language,
  OriginalChrome style, {
  required bool lexicon,
}) {
  final base = TextStyle(
    color: Color(style.codeInk),
    fontFamily: style.codeFont,
    fontFamilyFallback: _codeFallback(style),
    fontSize: style.codeSize,
    // Round upward before the browser converts the ratio to a CSS float.
    // Otherwise 36/13 loses 1/64 px per line on Windows 95.
    height: (style.bodyLineHeight / style.codeSize * 1e6).ceil() / 1e6,
  );
  final bold = style.id == 'neubrutalism' || style.id == 'neucomic';
  final dark = style.tokens.isDark;
  final ascii = style.id == 'ascii';
  // Neon and Jaspr retain the default GitHub theme for object keys.
  final github = !lexicon || style.id == 'neon';
  final classic = bold || !github;
  TextStyle paint(_Ink role) {
    final ink = switch (role) {
      _Ink.comment => style.comment,
      _Ink.string => style.string,
      _Ink.number => style.number,
      _Ink.keyword => style.keyword,
      _Ink.key when github => dark ? 0xffa5d6ff : 0xff0a3069,
      _Ink.literal ||
      _Ink.tag ||
      _Ink.builtIn when ascii && lexicon => style.keyword,
      _Ink.title when !(ascii && lexicon) =>
        dark
            ? 0xffd2a8ff
            : classic
            ? 0xff6f42c1
            : 0xff8250df,
      _Ink.builtIn =>
        dark
            ? 0xff7ee787
            : classic
            ? 0xff22863a
            : 0xff116329,
      _Ink.parameters when github => dark ? 0xffffa657 : 0xff953800,
      _Ink.variable when !ascii =>
        dark
            ? 0xffffa657
            : classic
            ? 0xffe36209
            : 0xff953800,
      _Ink.literal when github => style.number,
      _Ink.tag when github => dark ? 0xff7ee787 : 0xff116329,
      _ => style.codeInk,
    };
    final weight = !bold
        ? null
        : switch (role) {
            _Ink.string || _Ink.number => FontWeight.w600,
            _Ink.title || _Ink.keyword || _Ink.builtIn => FontWeight.w700,
            _ => null,
          };
    final italic = role == _Ink.comment && classic && !ascii;
    if (ink == style.codeInk && weight == null && !italic) return base;
    return base.copyWith(
      color: Color(ink),
      fontWeight: weight,
      fontStyle: italic ? FontStyle.italic : null,
    );
  }

  final ranges = <Text>[];
  void run(String value, TextStyle style) => ranges.add(
    Text(
      value,
      role: TextRole.code,
      whiteSpace: WhiteSpace.preWrap,
      style: style,
    ),
  );
  final grammar = _grammar(language);
  var offset = 0;
  if (grammar != null) {
    final colors = <_Ink, TextStyle>{};
    for (final match in grammar.pattern.allMatches(source)) {
      final role = grammar.role(match);
      if (role == _Ink.script) {
        if (offset < match.start) {
          run(source.substring(offset, match.start), base);
        }
        final script = highlightArticleCode(
          match[0]!,
          'js',
          style,
          lexicon: lexicon,
        );
        ranges.addAll(script.children.cast<Text>());
        offset = match.end;
        continue;
      }
      final token = colors.putIfAbsent(role, () => paint(role));
      if (identical(token, base)) continue;
      if (offset < match.start) {
        run(source.substring(offset, match.start), base);
      }
      run(match[0]!, token);
      offset = match.end;
    }
  }
  if (offset < source.length || ranges.isEmpty) {
    run(source.substring(offset), base);
  }
  return RichText(style: base, children: ranges);
}

// Android and Linux frequently lack the Courier faces used by the original
// pages. Keep their 0.6-em character advance with the bundled Hack face.
List<String>? _codeFallback(OriginalChrome style) =>
    style.codeFont.startsWith('Courier') ? const ['Hack', 'monospace'] : null;

// The web host supplies a native pre element with the original line box.
// Each host renders the same highlighted text and scrollable edge insets.
typedef ArticleListing = ({
  RichText text,
  OriginalChrome style,
  double trailing,
});
const articleListing = Slot<ArticleListing>('reader.listing');
const listingFrame = Slot<({Widget child, bool lexicon, bool feedback})>(
  'reader.listingFrame',
);

class _Code extends StatefulWidget {
  final String source, language;
  final bool lexicon, compact, listItem;
  const _Code(
    this.source,
    this.language, {
    required this.lexicon,
    required this.compact,
    required this.listItem,
  });
  @override
  State<_Code> createState() => _CodeState();
}

class _CodeState extends State<_Code> {
  Timer? timeout;
  String? status;
  bool hovering = false, tooltipOpen = false;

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

  @override
  Widget build(BuildContext context) {
    final s = originalChrome(context.theme);
    final ascii = s.id == 'ascii';
    final brutal = s.id == 'neubrutalism';
    final comic = s.id == 'neucomic';
    final lexicon = widget.lexicon;
    final outlined = !ascii && (lexicon || s.id == 'neon');
    final revealOnHover = !lexicon && !widget.compact;
    final visible = !revealOnHover || hovering || tooltipOpen || status != null;
    final tint = visible
        ? Color(
            status == 'Copied'
                ? s.tokens.success
                : ascii
                ? s.link
                : s.tokens.mutedForeground,
          )
        : const Color(0);
    final button = Card(
      variant: CardVariant.ghost,
      ariaLabel: 'Copy code',
      onTap: copy,
      border: false,
      borderRadius: s.radiusXs,
      padding: EdgeInsets.zero,
      child: ascii
          // Only the rule needs a backing color. The 44px tap target
          // extends into the listing and must stay transparent there.
          ? SizedBox(
              height: 44,
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: 24,
                  padding: EdgeInsets.symmetric(horizontal: lexicon ? 0 : 6),
                  alignment: Alignment.center,
                  color: visible ? Color(s.background) : null,
                  child: Text(
                    status == 'Copied' ? '[ ✓ ]' : '[ ${status ?? 'Copy'} ]',
                    selectable: false,
                    style: TextStyle(
                      fontFamily: s.bodyFont,
                      fontSize: 16,
                      height: 1,
                      color: tint,
                    ),
                  ),
                ),
              ),
            )
          : Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: visible && outlined ? Color(s.background) : null,
                border: outlined && visible
                    ? Border.all(color: Color(s.border))
                    : null,
                borderRadius: Radius.xs,
              ),
              child: Icon.catalogue(
                status == 'Copied'
                    ? ArcaneIcon.check
                    : status == null
                    ? ArcaneIcon.copy
                    : ArcaneIcon.x,
                tint: tint,
                size: IconSize.sm,
              ),
            ),
    );

    final text = highlightArticleCode(
      widget.source,
      widget.language,
      s,
      lexicon: lexicon,
    );
    // Scroll the padding with the listing. Copy floats over the first few
    // lines, so the remaining lines can use the full width of the panel.
    final trailing = ascii && lexicon
        ? 56.0
        : !lexicon && !brutal && !comic
        ? 50.0
        : s.codePadding;
    final content = PlatformSlot(
      articleListing,
      (text: text, style: s, trailing: trailing),
      fallback: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: EdgeInsets.only(
              top: s.codePaddingTop,
              bottom: s.codePaddingTop,
              left: s.codePadding,
              right: trailing,
            ),
            child: text,
          ),
        ),
      ),
    );
    // Classic cards have a two-pixel bevel. The original code block instead
    // uses a single flat border with the width supplied by the stylesheet.
    // Illustrated themes frame standalone listings. A nested example
    // inside a list has only the code surface and its insets.
    final framed = (brutal || comic) && !widget.listItem;
    final panel = brutal || comic || s.id == 'win95'
        ? Container(
            decoration: BoxDecoration(
              color: Color(s.codeBackground),
              border: Border.all(
                color: Color(s.codeBorder),
                width: s.id == 'win95' || framed ? s.codeBorderWidth : 0,
              ),
              borderRadius: comic ? Radius.md : Radius.none,
              boxShadow: [
                if (brutal && framed)
                  BoxShadow(color: Color(s.codeBorder), offsetX: 5, offsetY: 5),
              ],
            ),
            child: content,
          )
        : Card(
            variant: CardVariant.flat,
            backgroundColor: Color(s.codeBackground),
            border: s.codeBorderWidth > 0,
            borderColor: Color(s.codeBorder),
            borderRadius: s.codeRadius,
            padding: EdgeInsets.zero,
            fillWidth: true,
            child: content,
          );

    // A single glyph run keeps the rounded corners and horizontal stroke
    // on the same baseline even at fractional display scales.
    // The illustrated themes put the border on the positioning container.
    final inset = (lexicon ? 8.0 : 20.0) + (framed ? s.codeBorderWidth : 0.0);
    final block = Stack(
      children: [
        if (ascii)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                asciiRule(s, prefix: '╭', dotted: false),
                panel,
                asciiRule(s, prefix: '╰', dotted: false),
              ],
            ),
          )
        else
          panel,
        Positioned(
          top: ascii ? (lexicon ? 6.4 : 18.4) : inset,
          right: ascii ? (lexicon ? 12 : 24) : inset,
          child: ArcaneHoverCard(
            trigger: button,
            textContent: status ?? 'Copy code',
            showArrow: false,
            closeOnPress: true,
            onOpenChange: (open) => setState(() => tooltipOpen = open),
          ),
        ),
      ],
    );
    final interactive = revealOnHover
        ? OnHover(
            action: (value) => setState(() => hovering = value),
            child: block,
          )
        : block;
    return PlatformSlot(listingFrame, (
      child: interactive,
      lexicon: lexicon,
      feedback: status != null,
    ), fallback: interactive);
  }
}
