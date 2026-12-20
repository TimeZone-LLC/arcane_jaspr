part of 'app.dart';

// Keep the original reading order, including standalone demos that no
// longer occupy separate rows under Pages.
final _sequences = {
  for (final lexicon in [false, true])
    lexicon: [
      for (final group in _groups(lexicon)) ...[
        ...group.pages,
        if (!lexicon && group.name == 'Pages')
          for (final id in ['jaspr/ascii', 'jaspr/minimalism', 'jaspr/styling'])
            _pages[id]!,
      ],
    ],
};

// Long titles can wrap on just one side. Hosts size the two links together.
const readerPaging = Slot<List<Widget>>('reader.paging');

final _readingTimes = <String, String>{};

extension _Footer on _Layout {
  Widget _footerLabel(String title, {bool sidebar = false}) => Container(
    constraints: const BoxConstraints(minHeight: 44),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (sidebar && ascii)
          text(':: ', decorative: true, size: 13, color: accent),
        Flexible(
          child: text(
            title,
            decorative: true,
            size: sidebar ? 13 : 14,
            weight: brutal ? 700 : 400,
            height: _leading,
            underline: !sidebar && brutal,
            color: sidebar && brutal
                ? css.navInk
                : ascii || brutal
                ? css.link
                : css.tokens.mutedForeground,
            wrap: true,
          ),
        ),
      ],
    ),
  );

  Widget sidebarFooter() {
    final title = lexicon ? 'v1.0.0' : 'Built with Arcane Lexicon';
    const repo = 'https://github.com/TimeZone-LLC/arcane_lexicon';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!ascii) Container(height: 1, color: Color(line)),
        Card(
          variant: CardVariant.ghost,
          padding: const EdgeInsets.all(12),
          border: false,
          href: lexicon ? '$repo/releases' : repo,
          isExternal: true,
          ariaLabel: lexicon ? 'Arcane Lexicon releases, $title' : title,
          child: _footerLabel(title, sidebar: true),
        ),
      ],
    );
  }

  Widget siteFooter() {
    final links = NavigationRegion(
      label: 'Footer',
      child: Wrap(
        spacing: 24,
        children: [
          for (final e in siteLinks.entries)
            click(
              e.key,
              _footerLabel(e.key),
              () => state.openRoute(e.value),
              id: e.value,
            ),
          if (lexicon) github(_footerLabel('GitHub')),
        ],
      ),
    );
    // The site footer spans the article and its outline. Only Lexicon
    // reserves space for the credit before its links.
    final horizontal = neon ? padX : 32.0;
    final vertical = neon && !desktop ? 24.0 : 32.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ascii)
          rule()
        else
          Container(height: 1, color: Color(css.tokens.border)),
        Align(
          alignment: Alignment.topCenter,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 1440),
            // The one-pixel Ascii rule sits inside the top padding.
            padding: EdgeInsets.fromLTRB(
              horizontal,
              ascii ? vertical - 1 : vertical,
              horizontal,
              vertical,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 32,
              runSpacing: 8,
              children: [
                if (lexicon)
                  SizedBox(
                    width: math.min(
                      288.0,
                      math.max(0.0, available - 2 * horizontal),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        text(
                          'Built with Arcane Lexicon',
                          size: 14,
                          weight: 400,
                          height: _leading,
                          color: css.tokens.mutedForeground,
                          wrap: true,
                        ),
                      ],
                    ),
                  ),
                links,
              ],
            ),
          ),
        ),
        if (classic) const SizedBox(height: 5),
      ],
    );
  }

  double get _leading => comic
      ? 1.5
      : brutal
      ? 1.7
      : 1.6;

  List<Widget> footer(LexiconPage page) {
    final pages = _sequences[lexicon]!;
    final i = pages.indexOf(page);
    // The three original standalone showcases opt out of page navigation.
    final paging = i >= 0 && page.id != 'jaspr/styling';
    final metadata = !lexicon && page.body.trimLeft().startsWith('# ');
    final path = page.id.split('/').skip(1).join('/');
    final directory = lexicon
        ? 'example/content'
        : 'arcane_jaspr_docs/arcane_jaspr_docs_web/content';
    final file = page.isIndex ? (path.isEmpty ? 'index' : '$path/index') : path;
    final muted = css.tokens.mutedForeground;
    final editInk = ascii || brutal ? css.link : muted;
    final saved = state.saved.contains(state.current.id);
    final edit = Card(
      variant: CardVariant.ghost,
      href: '$repository/edit/arcane-ui/preview/$directory/$file.md',
      isExternal: true,
      ariaLabel: 'Edit this page',
      padding: EdgeInsets.zero,
      border: false,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 6,
        children: [
          // Keep the icon and label centered throughout the 44px tap target.
          SizedBox(
            width: 16,
            height: 44,
            child: Center(
              child: ascii
                  ? text('✎', decorative: true, size: 16, color: editInk)
                  : icon(ArcaneIcon.pencil, ink: editInk),
            ),
          ),
          text(
            'Edit this page',
            decorative: true,
            size: 14,
            height: _leading,
            color: editInk,
            underline: brutal,
            weight: brutal ? 700 : 400,
          ),
        ],
      ),
    );
    return [
      if (metadata) ...[const SizedBox(height: 32), _readingTime(page)],
      const SizedBox(height: 32),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          edit,
          click(
            saved ? 'Unsave this article' : 'Save this article',
            SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: icon(
                  saved ? ArcaneIcon.bookmarkCheck : ArcaneIcon.bookmark,
                  ink: muted,
                ),
              ),
            ),
            state.bookmark,
          ),
        ],
      ),
      if (page.tags.isNotEmpty) ...[
        const SizedBox(height: 32),
        _tags(page.tags),
      ],
      if (paging) ...[
        const SizedBox(height: 32),
        _paging(
          i > 0 ? pages[i - 1] : null,
          i + 1 < pages.length ? pages[i + 1] : null,
        ),
      ],
    ];
  }

  // Tags and pagination share the print stylesheet's outer frame. The
  // page links inside that frame retain their own smaller shadows.
  BoxDecoration get _printFrame => BoxDecoration(
    color: Color(css.tokens.card),
    border: Border(width: stroke, color: Color(line)),
    boxShadow: comic
        ? null
        : [BoxShadow(color: Color(line), offsetX: 5, offsetY: 5)],
  );

  Widget _tags(List<String> tags) {
    final muted = css.tokens.mutedForeground;
    return Container(
      padding: brutal
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 13.6)
          : null,
      decoration: brutal ? _printFrame : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!brutal) ...[
            Container(
              height: 1,
              color: Color(ascii ? css.tokens.border : line),
            ),
            const SizedBox(height: 24),
          ],
          text('Tags', size: 14, weight: 600, height: _leading, color: muted),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7.2,
            runSpacing: 8.8,
            children: [
              for (final tag in tags)
                text(
                  tag,
                  size: 13.76,
                  weight: 500,
                  height: 1.2,
                  color: muted,
                  wrap: true,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _readingTime(LexiconPage page) {
    final ink = css.tokens.mutedForeground;
    final duration = _readingTimes.putIfAbsent(
      page.id,
      () => calculateReadingTime(page.body).text,
    );
    final row = Row(
      spacing: 6,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (ascii)
          SizedBox(
            width: 16,
            child: Center(child: text('◷', size: 16, height: 1, color: ink)),
          )
        else
          icon(ArcaneIcon.clock, ink: ink),
        text(
          duration,
          size: 14,
          height: _leading,
          color: ink,
          weight: brutal ? 700 : 400,
        ),
      ],
    );
    if (!brutal) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!ascii) Container(height: 1, color: Color(css.tokens.border)),
          const SizedBox(height: 16),
          row,
        ],
      );
    }
    final offset = night ? 3.0 : 5.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13.6),
      decoration: BoxDecoration(
        color: Color(css.codeBackground),
        border: Border(color: Color(line), width: stroke),
        boxShadow: comic
            ? null
            : [BoxShadow(color: Color(line), offsetX: offset, offsetY: offset)],
      ),
      child: row,
    );
  }

  Widget _paging(LexiconPage? prev, LexiconPage? next) {
    final back = prev == null ? null : _PageLink(this, prev, false);
    final forward = next == null ? null : _PageLink(this, next, true);
    final pair = [
      back ?? const SizedBox.shrink(),
      forward ?? const SizedBox.shrink(),
    ];
    final links = scaled <= 640
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [?back, ?forward],
          )
        : PlatformSlot(
            readerPaging,
            pair,
            fallback: Row(
              spacing: 16,
              children: [for (final link in pair) Expanded(child: link)],
            ),
          );
    return NavigationRegion(
      label: 'Previous and next page',
      child: classic
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 1,
                  color: Color(night ? 0xff1c1c1c : 0xff808080),
                ),
                Container(
                  height: 1,
                  color: Color(night ? 0xff8e8e8e : 0xffffffff),
                ),
                const SizedBox(height: 10),
                links,
              ],
            )
          : brutal
          ? Container(decoration: _printFrame, child: links)
          : links,
    );
  }
}

class _PageLink extends StatefulWidget {
  final _Layout layout;
  final LexiconPage page;
  final bool next;
  const _PageLink(this.layout, this.page, this.next);
  @override
  State<_PageLink> createState() => _PageLinkState();
}

class _PageLinkState extends State<_PageLink> {
  bool hover = false;

  @override
  Widget build(BuildContext context) {
    final l = widget.layout, css = l.css, p = css.tokens;
    final next = widget.next;
    // Reading order includes the documentation index. Home opens the showcase.
    final target = _articleRoute(widget.page);
    final label = next ? 'Next' : 'Previous';
    final dir = next ? '→' : '←';
    final ink = l.ascii
        ? css.link
        : l.classic
        ? css.topbarInk
        : hover
        ? (l.brutal ? p.primaryForeground : p.accentForeground)
        : p.foreground;
    final muted = p.mutedForeground;
    final arrow = l.ascii
        ? SizedBox(
            width: 16,
            child: l.text(
              dir,
              decorative: true,
              size: 16,
              height: 1,
              color: muted,
            ),
          )
        : l.icon(
            next ? ArcaneIcon.arrowRight : ArcaneIcon.arrowLeft,
            ink: muted,
          );
    final panel = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: next ? MainAxisAlignment.end : MainAxisAlignment.start,
      spacing: 12,
      children: [
        if (!next) ...[
          if (l.ascii) l.text('[$dir]', decorative: true, color: ink, size: 16),
          arrow,
        ],
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: next
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            spacing: 4,
            children: [
              l.text(
                label,
                decorative: true,
                size: 13,
                height: l._leading,
                weight: l.brutal ? 700 : 400,
                color: muted,
                wrap: true,
              ),
              l.text(
                widget.page.title,
                decorative: true,
                size: 16,
                height: l._leading,
                weight: 500,
                color: ink,
                wrap: true,
              ),
            ],
          ),
        ),
        if (next) ...[
          arrow,
          if (l.ascii) l.text('[$dir]', decorative: true, color: ink, size: 16),
        ],
      ],
    );
    final fill = l.classic
        ? css.topbar
        : l.ascii
        ? css.background
        : hover
        ? (l.brutal ? p.primary : p.accent)
        : l.brutal
        ? css.codeBackground
        : p.background;
    final shadow = l.brutal && !l.comic && !hover;
    final box = Container(
      width: double.infinity,
      padding: l.classic
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 6)
          : const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Color(fill),
        border: l.ascii || l.classic
            ? null
            : Border(
                color: Color(l.brutal ? l.line : p.border),
                width: l.stroke,
              ),
        borderRadius: l.comic
            ? Radius.md
            : css.radius == 0
            ? Radius.none
            : Radius.md,
        boxShadow: shadow
            ? [BoxShadow(color: Color(l.line), offsetX: 3, offsetY: 3)]
            : null,
      ),
      child: panel,
    );
    return OnHover(
      action: (value) => setState(() => hover = value),
      child: l.click(
        '$label, ${widget.page.title}',
        l.classic ? l.bevel(box) : box,
        () => l.state.openRoute(target),
        id: target,
        radius: css.radius,
      ),
    );
  }
}
