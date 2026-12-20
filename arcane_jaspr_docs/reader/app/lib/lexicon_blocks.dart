import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/disclosure_face.dart';
import 'package:markdown/markdown.dart' as md;

const _native = bool.fromEnvironment('dart.library.ui');

// Match the browser's CSS families with named native faces. Keep a bundled
// face last for devices that lack the desktop serif or monospace families.
TextStyle _inlineStyle(TextStyle style) {
  if (!_native) return style;
  return switch (style.fontFamily) {
    'serif' => style.copyWith(
      fontFamily: 'Times',
      fontFamilyFallback: const [
        'Times New Roman',
        'Noto Serif',
        '.AppleSystemUIFont',
        'Inter',
      ],
    ),
    'Courier' => style.copyWith(fontFamilyFallback: const ['Hack']),
    'sans-serif' => style.copyWith(
      fontFamily: '.AppleSystemUIFont',
      fontFamilyFallback: const ['Roboto', 'Inter'],
      // Native SF text lacks the browser's optical spacing at 16px.
      letterSpacing: -.31,
    ),
    _ => style,
  };
}

// Lexicon's inline keys and paths use their own line boxes within prose.
typedef LexiconInline = ({
  Text label,
  Widget? icon,
  EdgeInsets padding,
  Border border,
  Color fill,
  Radius radius,
});
const lexiconLinkHover = Slot<Widget>('reader.lexiconLinkHover');
const lexiconInlineSlot = Slot<LexiconInline>('reader.lexiconInline');
const lexiconTabsSlot = Slot<({OriginalChrome style, ArcaneTabs tabs})>(
  'reader.lexiconTabs',
);

Widget lexiconInline(String value, OriginalChrome style, {required bool path}) {
  final ascii = style.id == 'ascii';
  final bold = style.id == 'neubrutalism';
  final neon = style.id == 'neon';
  final muted = Color(style.tokens.mutedForeground);
  final label = Text(
    value,
    style: _inlineStyle(
      TextStyle(
        fontFamily: style.codeFont,
        fontSize: path ? (ascii ? 13.76 : 14) : 12.48,
        height: path ? (neon ? 1.7 : 1.15) : 1,
        fontWeight: !path
            ? FontWeight.w600
            : bold
            ? FontWeight.w700
            : neon
            ? FontWeight.w500
            : FontWeight.w400,
        color: Color(path ? style.inlineInk : style.tokens.foreground),
      ),
    ),
  );
  final Widget? icon = !path
      ? null
      : ascii
      ? Text(
          '▤',
          excludeSemantics: true,
          style: label.style!.copyWith(color: muted, fontSize: 12, height: 1),
        )
      : Icon.catalogue(ArcaneIcon.fileText, size: IconSize.xs, tint: muted);
  final padding = !path
      ? const EdgeInsets.symmetric(horizontal: 5.76, vertical: 1.92)
      : ascii
      ? EdgeInsets.zero
      : EdgeInsets.symmetric(horizontal: 6, vertical: bold ? 1 : 2);
  final border = Border(
    color: Color(style.tokens.border),
    width: path && bold ? 2 : 1,
  );
  final radius = switch (path ? style.id : '') {
    'shadcn' => Radius.sm,
    'neon' => Radius.xs,
    _ => Radius.none,
  };
  final fill = Color(path ? style.inlineBackground : style.tokens.muted);
  return PlatformSlot(
    lexiconInlineSlot,
    (
      label: label,
      icon: icon,
      padding: padding,
      border: border,
      fill: fill,
      radius: radius,
    ),
    fallback: Container(
      constraints: path
          ? null
          : const BoxConstraints(minWidth: 23.2, minHeight: 21.6),
      padding: padding,
      decoration: BoxDecoration(
        color: fill,
        border: border,
        borderRadius: radius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 5.12,
        children: [
          if (icon != null)
            if (ascii)
              Container(
                constraints: const BoxConstraints(minWidth: 12),
                alignment: Alignment.center,
                child: icon,
              )
            else
              icon,
          Flexible(child: label),
        ],
      ),
    ),
  );
}

/// Ordinary quotes retain the article's Markdown layout and inline links.
/// The ASCII renderer supplies its own terminal markers.
Widget lexiconBlockquote(
  md.Element node,
  OriginalChrome style,
  Widget Function(List<md.Node>) blocks,
) {
  final children = node.children ?? const <md.Node>[];
  final edge = Color(style.border);
  if (style.id == 'minimalism' || style.id == 'neubrutalism') {
    final bold = style.id == 'neubrutalism';
    // Minimalism's border encloses the last paragraph's bottom margin.
    final trailing = children.lastOrNull;
    final bottom = trailing is md.Element && trailing.tag == 'p' ? 20.0 : 0.0;
    return Container(
      padding: bold
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
          : EdgeInsets.fromLTRB(20, 16, 20, 16 + bottom),
      decoration: BoxDecoration(
        color: bold ? Color(style.tokens.info) : null,
        border: bold
            ? Border(color: Color(style.controlBorder), width: 3)
            : Border(color: edge.withOpacity(.45)),
      ),
      child: blocks(children),
    );
  }
  return Stack(
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 20),
        child: blocks([
          for (final child in children)
            if (child is md.Element && child.tag == 'p')
              md.Element('p', [md.Element('em', child.children)])
            else
              child,
        ]),
      ),
      Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: 4,
        child: Container(
          color: style.id == 'shadcn' ? edge.withOpacity(.38) : edge,
        ),
      ),
    ],
  );
}

/// Render the multi-part documentation examples using the same controls as
/// the component demos. Body content still goes through the article renderer.
Widget lexiconBlock(
  md.Element node,
  OriginalChrome style,
  TextStyle body,
  Widget Function(List<md.Node>) blocks, {
  required double viewportWidth,
  Widget Function(String, String, Widget)? link,
  Widget Function(List<md.Node>, TextStyle)? alertBody,
}) {
  final attrs = node.attributes;
  final kind = attrs['kind']!;
  final children = node.children ?? const <md.Node>[];
  final items = children.whereType<md.Element>();
  final leading = style.bodyLineHeight / style.bodySize;
  final ink = Color(style.heading);
  final title = body.copyWith(
    color: ink,
    fontSize: 15.36,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );
  final rule = Container(height: 1, color: Color(style.tokens.border));
  Widget column(List<Widget> parts, {double gap = 0}) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: gap,
    children: parts,
  );
  final muted = body.copyWith(color: Color(style.tokens.mutedForeground));
  final description = style.id == 'neubrutalism' && attrs.containsKey('href')
      ? muted.copyWith(fontWeight: FontWeight.w700)
      : muted;
  final heading = attrs['title'] ?? attrs['label'] ?? '';
  final small = title.copyWith(fontSize: 11.52, fontWeight: FontWeight.w700);
  Widget nested(md.Element child) => lexiconBlock(
    child,
    style,
    body,
    blocks,
    viewportWidth: viewportWidth,
    link: link,
    alertBody: alertBody,
  );
  Widget linked(Widget child, {Widget Function()? feedback}) {
    final href = attrs['href'];
    if (href == null || link == null) return child;
    final target = link(heading.isEmpty ? href : heading, href, child);
    if (target is! Card || target.href == null) return target;
    // Lexicon rows keep their position and rules through hover and press.
    // Preserve the article's internal navigation and external link handling.
    return Card.ghost(
      href: target.href,
      onNavigate: target.onNavigate,
      isExternal: target.isExternal,
      ariaLabel: target.ariaLabel,
      fillWidth: target.fillWidth,
      padding: target.padding,
      feedbackChild: () {
        final active = feedback?.call() ?? child;
        if (style.id == 'ascii' || style.id == 'neubrutalism') return active;
        return PlatformSlot(lexiconLinkHover, active, fallback: active);
      },
      child: child,
    );
  }

  Widget content(md.Element item, [TextStyle? textStyle]) {
    final nodes = item.children ?? const <md.Node>[];
    if (nodes case [md.Element(tag: 'p', children: final spans?)]) {
      // Lexicon renders plain component descriptions literally, including
      // backticks. Keep real links and richer Markdown on the article path.
      final literal =
          item.attributes['richCallout'] == 'true' ||
          const {
            'Tile',
            'Step',
            'Accordion',
            'Expandable',
          }.contains(item.attributes['kind']);
      if (spans.every(
        (n) => n is md.Text || literal && n is md.Element && n.tag == 'code',
      )) {
        return Text(
          spans.map((n) => n is md.Text ? n.text : '`${n.textContent}`').join(),
          role: TextRole.paragraph,
          style: textStyle ?? body.copyWith(fontSize: 14.4, height: 1.55),
        );
      }
    }
    // Preserve the alert typography through Markdown links and emphasis.
    if (attrs.containsKey('richCallout') &&
        alertBody != null &&
        textStyle != null) {
      return alertBody(nodes, textStyle);
    }
    return blocks(nodes);
  }

  switch (kind) {
    case 'CardGroup':
    case 'Tiles':
    case 'ResourceGrid':
    case 'FieldGroup':
    case 'Color':
      return column([
        rule,
        for (final item in items) ...[nested(item), rule],
      ]);
    case 'Card':
    case 'Tile':
    case 'Resource':
      final tile = kind == 'Tile';
      final resource = kind == 'Resource';
      final print = style.id == 'neubrutalism';
      Widget face(bool active) {
        final decoration =
            attrs.containsKey('href') &&
                (print ||
                    style.id == 'minimalism' ||
                    style.id == 'shadcn' ||
                    active && style.id == 'neon')
            ? TextDecoration.underline
            : null;
        final row = Padding(
          padding: EdgeInsets.symmetric(
            vertical: resource
                ? 13.12
                : tile
                ? 14.4
                : 16,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              if (attrs['icon'] case final String name)
                SizedBox(
                  width: resource ? 20 : 24,
                  child: Center(
                    child: _icon(
                      style,
                      name,
                      size: resource ? IconSize.sm : IconSize.md,
                      muted: true,
                    ),
                  ),
                ),
              Expanded(
                child: column([
                  if (resource && attrs['label'] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        attrs['label']!.toUpperCase(),
                        role: TextRole.paragraph,
                        style: small.copyWith(
                          fontSize: 10.88,
                          height: 1,
                          color: muted.color,
                          decoration: decoration,
                        ),
                      ),
                    ),
                  Text(
                    heading,
                    style: title.copyWith(
                      fontSize: resource
                          ? 14.72
                          : tile
                          ? 15.04
                          : 15.68,
                      height: resource ? 1.25 : 1.3,
                      fontWeight: resource ? FontWeight.w700 : FontWeight.w600,
                      // Keep print headings readable on the primary fill.
                      color: active
                          ? Color(
                              print
                                  ? style.tokens.primaryForeground
                                  : style.tokens.primary,
                            )
                          : ink,
                      decoration: decoration,
                    ),
                  ),
                  if (children.isNotEmpty && (tile || resource))
                    const SizedBox(height: 5.6),
                  if (children.isNotEmpty)
                    content(
                      node,
                      description.copyWith(
                        fontSize: tile || resource ? 13.76 : 14.4,
                        height: 1.5,
                        decoration: decoration,
                      ),
                    ),
                ]),
              ),
            ],
          ),
        );
        return print && active
            ? Container(color: Color(style.tokens.primary), child: row)
            : row;
      }
      return linked(face(false), feedback: () => face(true));
    case 'Columns':
      final digits = (attrs['cols'] ?? '').replaceAll(RegExp(r'[^0-9]'), '');
      final count = (int.tryParse(digits) ?? 2).clamp(1, 4);
      // Lexicon stacks by window width even when the article is narrower.
      return ResponsiveGrid(
        columns: Adaptive(compact: viewportWidth <= 900 ? 1 : count),
        spacing: 14.4,
        children: items.map(nested).toList(),
      );
    case 'Column':
      return items.firstOrNull?.tag == 'lexicon'
          ? column(items.map(nested).toList())
          : content(node);
    case 'Color.Item':
      final value = attrs['value'] ?? node.textContent;
      final color = RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)
          ? Color(0xff000000 | int.parse(value.substring(1), radix: 16))
          : null;
      return Row(
        children: [
          Container(width: 64, height: 61.3, color: color),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 11.2,
                vertical: 9.6,
              ),
              child: column([
                Text(
                  heading,
                  style: small.copyWith(fontSize: 13.44, height: 1.2),
                ),
                const SizedBox(height: 3.84),
                Text(
                  value,
                  style: _inlineStyle(
                    muted.copyWith(
                      fontFamily: style.codeFont,
                      fontSize: 12.48,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 7.2),
                if (attrs.containsKey('value') && children.isNotEmpty)
                  content(node),
              ]),
            ),
          ),
        ],
      );
    case 'Endpoint':
      final compact = viewportWidth <= 640;
      final method = (attrs['method'] ?? 'GET').trim().toUpperCase();
      final path = (attrs['path'] ?? attrs['url'] ?? node.textContent).trim();
      final edge = Color(style.tokens.border);
      final mono = body.copyWith(
        fontFamily: style.codeFont,
        height: style.bodyLineHeight / style.bodySize,
        color: Color(style.tokens.foreground),
      );
      final verb = Text(
        method,
        role: TextRole.paragraph,
        style: mono.copyWith(
          fontSize: 12.16,
          fontWeight: FontWeight.w800,
          color: switch (method) {
            'GET' => const Color(0xff22c55e),
            'POST' => const Color(0xff3b82f6),
            'PUT' || 'PATCH' => const Color(0xfff59e0b),
            'DELETE' => const Color(0xffef4444),
            _ => mono.color,
          },
        ),
      );
      final address = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8.8),
        child: Text(
          path.isEmpty ? '/' : path,
          role: TextRole.paragraph,
          style: mono.copyWith(fontSize: 13.76),
        ),
      );
      return Container(
        decoration: BoxDecoration(
          color: Color(style.tokens.card),
          border: Border(color: edge),
        ),
        child: compact
            ? column([
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11.2,
                    vertical: 8.8,
                  ),
                  child: verb,
                ),
                rule,
                address,
              ])
            : Stack(
                children: [
                  Row(
                    children: [
                      SizedBox(width: 72, child: Center(child: verb)),
                      Expanded(child: address),
                    ],
                  ),
                  Positioned(
                    left: 71,
                    top: 0,
                    bottom: 0,
                    width: 1,
                    child: Container(color: edge),
                  ),
                ],
              ),
      );
    case 'ParamField':
    case 'ResponseField':
      final location = const [
        'query',
        'body',
        'path',
        'header',
        'cookie',
      ].where(attrs.containsKey).firstOrNull;
      Widget label(String text, {bool type = false, Color? color}) => Padding(
        padding: type
            ? const EdgeInsets.symmetric(horizontal: 7.2, vertical: 4)
            : const EdgeInsets.symmetric(horizontal: 6.72, vertical: 3.52),
        // Use a block line box so the surrounding paragraph's height
        // does not increase the height of each compact field label.
        child: Text(
          text,
          role: TextRole.paragraph,
          style: type
              ? muted.copyWith(fontSize: 11.84, height: 1)
              : small.copyWith(height: 1, letterSpacing: .2304, color: color),
        ),
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: column([
          Wrap(
            spacing: 7.2,
            runSpacing: 5.6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                attrs[location] ?? attrs['name'] ?? heading,
                style: small.copyWith(
                  fontSize: 14.24,
                  height: style.bodyLineHeight / style.bodySize,
                ),
              ),
              if (location != null)
                label(
                  location.toUpperCase(),
                  color: Color(
                    PaletteGenerator.blendColors(
                      style.tokens.primary,
                      style.tokens.foreground,
                      .7,
                    ),
                  ),
                ),
              if (attrs['type'] case final String type) label(type, type: true),
              if (attrs['required'] == 'true')
                label('REQUIRED', color: const Color(0xffef4444)),
            ],
          ),
          if (children.isNotEmpty)
            content(node, muted.copyWith(fontSize: 13.92, height: 1.55)),
        ], gap: 8),
      );
    case 'Badge':
      return Text(node.textContent, style: _inlineStyle(body));
    case 'BadgeRow':
      // Lexicon leaves the badge tags inline, with whitespace between labels.
      final rowStyle = _inlineStyle(body);
      return RichText(
        style: rowStyle,
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) Text(' ', style: _native ? rowStyle : null),
            nested(item),
          ],
        ],
      );
    case 'IconRow':
      return Wrap(
        // Adjacent inline tags in Lexicon are separated by one prose space.
        spacing: switch (style.bodyFont) {
          'ArcaneMono' => 9.64,
          'sans-serif' => 4.19,
          'serif' => 4,
          _ => 4.5,
        },
        runSpacing: 6,
        children: items.map(nested).toList(),
      );
    case 'Icon':
      final name = attrs['name'] ?? node.textContent;
      return _icon(
        style,
        name,
        label: name,
        size: attrs['size'] == 'sm' ? IconSize.sm : IconSize.md,
      );
    case 'Tooltip':
      return ArcaneTooltip(
        text: attrs['tip'] ?? '',
        child: Text(node.textContent, style: body),
      );
    case 'Panel':
    case 'Banner':
    case 'Update':
      final panel = kind == 'Panel';
      final banner = kind == 'Banner';
      final decoration =
          attrs.containsKey('href') &&
              const {'minimalism', 'shadcn', 'neubrutalism'}.contains(style.id)
          ? TextDecoration.underline
          : null;
      final (inset, titleSize) = switch (kind) {
        'Panel' => (15.2, 14.4),
        'Banner' => (12.8, 14.56),
        _ => (13.6, 14.08),
      };
      // The inline panel title sits on the surrounding prose baseline.
      final baselineInset = switch (style.id) {
        'ascii' => 5.36,
        'minimalism' => 3.36,
        'neon' => style.tokens.isDark ? 1.36 : .36,
        'shadcn' when style.tokens.isDark => 3.36,
        _ => 2.36,
      };
      final icon = switch (kind) {
        'Banner' => attrs['icon'] ?? 'info',
        'Update' => 'clock',
        _ => attrs['icon'],
      };
      return linked(
        column([
          rule,
          Padding(
            padding: EdgeInsets.only(
              top: panel ? inset + baselineInset : inset,
              bottom: inset,
            ),
            child: column([
              Row(
                spacing: panel ? 7.2 : 8,
                children: [
                  if (icon != null) _icon(style, icon, muted: !banner),
                  Expanded(
                    child: Text(
                      heading,
                      role: TextRole.paragraph,
                      style: small.copyWith(
                        fontSize: titleSize,
                        decoration: decoration,
                        height: banner ? 1.25 : 1.2,
                      ),
                    ),
                  ),
                  if (attrs['date'] case final String date)
                    Text(
                      date,
                      role: TextRole.paragraph,
                      style: muted.copyWith(fontSize: 12.48),
                    ),
                ],
              ),
              content(
                node,
                description.copyWith(
                  fontSize: panel ? 14.4 : 14.08,
                  decoration: decoration,
                  height: banner ? leading : 1.55,
                ),
              ),
            ], gap: panel ? 9.6 : 8),
          ),
          rule,
        ]),
      );
    case 'Frame':
      // The label shares a line with the article baseline above the body.
      final descent = switch (style.id) {
        'minimalism' => 1.84,
        'neubrutalism' => 1.72,
        'neon' => style.tokens.isDark ? 2.16 : 3.16,
        'shadcn' when style.tokens.isDark => 1.84,
        _ => 2.84,
      };
      return column([
        rule,
        if (heading.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: 8, bottom: descent),
            child: Text(
              heading.toUpperCase(),
              role: TextRole.paragraph,
              style: small.copyWith(
                fontSize: 11.52,
                height: leading,
                letterSpacing: 11.52 * .03,
                color: muted.color,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14.4),
          child: blocks(children),
        ),
        if (attrs['caption'] case final String caption) ...[
          rule,
          Padding(
            padding: const EdgeInsets.only(top: 8.8, bottom: 10.4),
            child: Text(
              caption,
              role: TextRole.paragraph,
              style: muted.copyWith(fontSize: 13.12, height: 1.45),
            ),
          ),
        ],
        rule,
      ]);
    case 'View':
    case 'CodeGroup':
      final code = kind == 'CodeGroup';
      final grouped = code && style.id == 'neubrutalism';
      final divider = grouped
          ? Container(height: 3, color: Color(style.codeBorder))
          : rule;
      final group = column([
        if (!grouped) divider,
        if (heading.isNotEmpty) ...[
          Container(
            color: grouped ? Color(style.tokens.muted) : null,
            padding: EdgeInsets.symmetric(vertical: code ? 8 : 9.6),
            child: Text(
              code ? heading.toUpperCase() : heading,
              role: TextRole.paragraph,
              style: small.copyWith(
                fontFamily: grouped ? style.headingFont : body.fontFamily,
                fontSize: code ? 12.48 : 13.76,
                height: code ? 1 : 1.2,
                letterSpacing: code ? 12.48 * .03 : null,
                color: code && !grouped ? muted.color : ink,
                fontWeight: grouped ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
          divider,
        ],
        // The illustrated style shares one frame between listings. As in a
        // list item, each nested listing keeps its copy action and padding.
        if (grouped &&
            blocks is Widget Function(List<md.Node>, {bool listItem}))
          column([
            for (final (index, child) in children.indexed) ...[
              if (index > 0) divider,
              blocks([child], listItem: true),
            ],
          ])
        else
          Padding(
            padding: EdgeInsets.symmetric(vertical: code ? 24 : 12.8),
            child: blocks(children),
          ),
        if (!grouped) divider,
      ]);
      if (!grouped) return group;
      return Container(
        decoration: BoxDecoration(
          color: Color(style.tokens.card),
          border: Border.all(color: Color(style.codeBorder), width: 3),
          boxShadow: [
            BoxShadow(color: Color(style.codeBorder), offsetX: 5, offsetY: 5),
          ],
        ),
        child: group,
      );
    case 'Tabs':
      final index = items.toList().indexWhere(
        (item) => item.attributes['value'] == attrs['defaultValue'],
      );
      final tabs = ArcaneTabs(
        key: ValueKey(node),
        label: attrs['label'] ?? 'Tabs',
        // Native tab strips need extra spacing to match the prose panel.
        panelGap: switch (style.id) {
          'shadcn' || 'minimalism' => 21,
          'neon' => 2,
          'ascii' => 1,
          _ => 4.5,
        },
        initialIndex: index < 0 ? 0 : index,
        tabs: [
          for (final (i, item) in items.indexed)
            ArcaneTabItem(
              label:
                  item.attributes['label'] ??
                  item.attributes['value'] ??
                  'Tab ${i + 1}',
              content: content(item, body),
            ),
        ],
      );
      return PlatformSlot(lexiconTabsSlot, (
        style: style,
        tabs: tabs,
      ), fallback: tabs);
    case 'AccordionGroup':
    case 'Accordion':
    case 'Expandable':
      final standalone = kind == 'Expandable';
      return _MarkdownAccordion(
        key: ValueKey(node),
        style: style,
        standalone: standalone,
        items: [
          for (final (i, item)
              in (kind == 'AccordionGroup' ? items : [node]).indexed)
            ArcaneAccordionItem(
              id: '$i',
              title: item.attributes['title'] ?? 'Details',
              defaultOpen: item.attributes['defaultOpen'] == 'true',
              customTitle: Text(
                item.attributes['title'] ?? 'Details',
                style: standalone
                    ? body.copyWith(color: ink)
                    : title.copyWith(fontSize: 15.2, height: 1.35),
              ),
              customContent: content(
                item,
                standalone
                    ? body
                    : muted.copyWith(fontSize: 14.4, height: 1.55),
              ),
            ),
        ],
      );
    case 'Steps':
      final compact = viewportWidth <= 700;
      final diameter = compact ? 31.2 : 33.6;
      final steps = items.toList();
      Widget step(int index, md.Element item) {
        final last = index == steps.length - 1;
        final marker = Container(
          margin: const EdgeInsets.only(top: 2.4),
          width: diameter,
          height: diameter,
          alignment: Alignment.center,
          child: Text(
            '${index + 1}',
            style: small.copyWith(fontSize: 14.4, height: 1),
          ),
        );
        final main = Padding(
          padding: const EdgeInsets.only(top: 5.6, bottom: 13.6),
          child: column([
            if (item.attributes['title'] case final String heading)
              Text(heading, style: title),
            content(item, muted.copyWith(fontSize: 14.4, height: 1.55)),
          ], gap: 7.2),
        );
        if (compact) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [marker, main],
          );
        }
        return Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14.4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16.8,
                children: [
                  marker,
                  Expanded(child: main),
                ],
              ),
            ),
            // The original connector spans the gap up to the next marker.
            // Layering the primary color also handles transparent ASCII rules.
            if (!last)
              Positioned(
                left: 16.8,
                top: 37.6,
                bottom: 0,
                width: 1,
                child: Container(
                  color: Color(style.tokens.border),
                  child: Container(
                    height: double.infinity,
                    color: Color(style.tokens.primary).withOpacity(.35),
                  ),
                ),
              ),
          ],
        );
      }
      return column([
        for (final (index, item) in steps.indexed) step(index, item),
      ], gap: compact ? 14.4 : 0);
    case 'Tree':
    case 'Tree.Folder':
      // The tree inherits list indentation, markers and item margins from
      // the active prose style. A nested branch also keeps its list margin.
      final root = kind == 'Tree';
      final ascii = style.id == 'ascii';
      final bold = style.id == 'neubrutalism';
      final neon = style.id == 'neon';
      final itemMargin = ascii || bold
          ? 0.0
          : neon
          ? 4.0
          : 8.0;
      final indent = ascii
          ? 19.28
          : bold
          ? 0.0
          : 24.0;
      final branch = column([
        if (root) rule,
        for (final item in items)
          column([
            if (ascii)
              Text('+', style: body.copyWith(color: Color(style.link))),
            Padding(
              padding: EdgeInsets.only(left: indent, bottom: itemMargin),
              child: item.attributes['kind'] == 'Tree.Folder'
                  ? column([nested(item), rule])
                  : nested(item),
            ),
          ]),
      ], gap: root ? 0 : 4.8);
      if (root) return branch;
      return _TreeFolder(
        key: ValueKey(node),
        style: style,
        summary: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.8),
          child: Container(
            constraints: BoxConstraints(minHeight: style.bodyLineHeight),
            alignment: Alignment.centerLeft,
            child: Text(
              attrs['name'] ?? attrs['title'] ?? 'Folder',
              style: title.copyWith(fontSize: 13.92, height: 1.25),
            ),
          ),
        ),
        open: attrs['defaultOpen'] == 'true',
        child: Padding(
          padding: EdgeInsets.only(
            // The print style resets root list indentation only. Nested
            // branches keep the tree stylesheet's .95rem left padding.
            left: bold ? 15.2 : 0,
            right: 9.6,
            bottom:
                9.6 +
                (ascii || bold
                    ? 0
                    : neon
                    ? 16
                    : 20),
          ),
          child: branch,
        ),
      );
    case 'Tree.File':
      return Padding(
        // The original sans-serif labels can use part of the trailing
        // inset before wrapping. Leave the monospace column width intact.
        padding: EdgeInsets.fromLTRB(
          8.8,
          6.72,
          style.bodyFont == 'sans-serif' ? 6.4 : 8.8,
          12.32,
        ),
        child: column([
          Row(
            spacing: 6.08,
            children: [
              SizedBox(
                width: 16,
                height: style.bodyLineHeight,
                child: Center(child: _icon(style, 'file-text')),
              ),
              Expanded(
                child: Text(
                  attrs['name'] ?? attrs['label'] ?? attrs['title'] ?? '',
                  role: TextRole.paragraph,
                  style: muted.copyWith(fontSize: 13.44),
                ),
              ),
            ],
          ),
          if (children.isNotEmpty)
            content(node, muted.copyWith(fontSize: 13.44)),
        ], gap: 5.6),
      );
    default:
      final rich = attrs['richCallout'] == 'true';
      final brutal = style.id == 'neubrutalism';
      final colors = style.tokens;
      final (icon, glyph, accent) = switch (kind) {
        'Tip' || 'Check' => (ArcaneIcon.lightbulb, '◇', colors.success),
        'Warning' => (ArcaneIcon.triangleAlert, '!', colors.warning),
        'Caution' => (ArcaneIcon.octagonAlert, '◇', colors.destructive),
        'Important' => (ArcaneIcon.circleAlert, '!', colors.primary),
        _ => (ArcaneIcon.info, 'i', colors.info),
      };
      final label = attrs['title'] ?? '';
      // Markdown alert titles inherit the paragraph ink. The illustrated
      // stylesheet keeps both lines bright inside its dark alert panel.
      // Charcoal, Cream and Slate fall below 4.5:1 with muted text.
      final surface = brutal ? colors.card : style.articleBackground;
      final message =
          colors.isDark &&
              (rich || !brutal) &&
              contrastRatio(colors.mutedForeground, surface) >= 4.5
          ? muted
          : body;
      final edge = Color(style.controlBorder);
      // In a GitHub alert, adjacent paragraph margins collapse. A rich
      // callout has a separate title row and a padded content region.
      final gap = rich
          ? 10.4
          : switch (style.id) {
              'minimalism' || 'shadcn' => 20.0,
              'neon' => 16.0,
              _ => 8.0,
            };
      Widget header = Text(
        label.isEmpty ? kind : label,
        role: TextRole.paragraph,
        transform: rich ? null : TextTransform.uppercase,
        style: title.copyWith(
          color: rich ? ink : message.color,
          fontFamily: brutal ? style.headingFont : style.bodyFont,
          fontWeight: brutal ? FontWeight.w900 : FontWeight.w700,
          fontSize: 14,
          height: rich ? 1.25 : 1.55,
          letterSpacing: rich ? .14 : null,
        ),
      );
      // Only tagged callouts have an icon in the original. Keep the kind
      // accessible even when a custom title replaces the default wording.
      if (label.isNotEmpty && label != kind) {
        header = ControlGroup(label: kind, child: header);
      }
      if (rich) {
        final mark = style.id == 'ascii'
            ? Text(
                glyph,
                excludeSemantics: true,
                style: title.copyWith(
                  color: Color(accent),
                  fontSize: 16,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .14,
                ),
              )
            : Icon.catalogue(
                icon,
                size: IconSize.sm,
                tint: Color(brutal ? colors.primaryForeground : accent),
              );
        header = Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 8,
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: brutal
                  ? BoxDecoration(
                      color: Color(colors.primary),
                      border: Border.all(color: edge, width: 2),
                      boxShadow: [
                        BoxShadow(color: edge, offsetX: 2, offsetY: 2),
                      ],
                    )
                  : null,
              child: mark,
            ),
            Expanded(child: column([header])),
          ],
        );
      }
      final inner = column([
        header,
        if (children.isNotEmpty)
          content(
            node,
            message.copyWith(fontSize: 14, height: rich ? 1.625 : 1.55),
          ),
      ], gap: gap);
      if (brutal) {
        final offset = rich ? 5.0 : 3.0;
        return Container(
          padding: rich
              ? const EdgeInsets.symmetric(vertical: 16, horizontal: 17.6)
              : const EdgeInsets.symmetric(vertical: 11.2),
          decoration: BoxDecoration(
            color: Color(colors.card),
            border: Border(
              color: rich ? edge : Color(accent),
              width: rich ? 3 : 4,
            ),
            boxShadow: [
              BoxShadow(color: edge, offsetX: offset, offsetY: offset),
            ],
          ),
          child: inner,
        );
      }
      return column([
        rule,
        Padding(
          padding: EdgeInsets.symmetric(vertical: rich ? 14.4 : 11.2),
          child: inner,
        ),
        rule,
      ]);
  }
}

// Lexicon's disclosure rows share the article typography and rules. Keep the
// platform disclosure trigger for focus, keyboard and expanded semantics.
class _MarkdownAccordion extends ArcaneAccordion {
  final OriginalChrome style;
  final bool standalone;

  const _MarkdownAccordion({
    required this.style,
    required this.standalone,
    required super.items,
    super.key,
  }) : super(allowMultiple: true);

  @override
  State<_MarkdownAccordion> createState() => _MarkdownAccordionState();
}

class _MarkdownTriggerFace extends DisclosureFace {
  final bool folder;
  final OriginalChrome chrome;
  _MarkdownTriggerFace(this.chrome, {this.folder = false, bool grouped = false})
    : super(
        ButtonStyleId.values.byName(chrome.id),
        chrome.tokens,
        grouped,
        DisclosureVariant.minimal,
      );

  @override
  double get vertical => accordion ? 13.6 : 0;
  @override
  bool get underline => false;
  @override
  bool get inline => false;
  @override
  double get horizontal => folder ? 11.2 : 0;
  @override
  double get iconGap => folder ? 6.4 : 12;
  // Only a standalone summary inherits the ASCII accent on hover.
  // Grouped and folder markers keep their muted ink and square cells.
  @override
  bool get ascii => !folder && !accordion && super.ascii;
  @override
  double get iconWidth => 16;
  @override
  double get iconHeight => folder ? 16 : chrome.bodyLineHeight;
  // Lucide sits on the prose baseline. The ASCII glyph is a centered cell.
  @override
  double get iconTopInset {
    if (folder || style == ButtonStyleId.ascii) return 0;
    final ascent = switch (chrome.bodyFont) {
      'serif' => 3.0,
      'Inter' => 2.5,
      _ => 2.0,
    };
    return (iconHeight - iconSize) / 2 - ascent;
  }

  @override
  bool get intrinsicMarker => false;
  @override
  int get iconInk => colors.mutedForeground;
  @override
  int get hoverFill => fill;
  @override
  String? mark(bool expanded) => style == ButtonStyleId.ascii ? '⌄' : null;
  @override
  double turns(bool expanded) => expanded ? .5 : 0;
}

// Tree folders have the same insets in every Lexicon style. The theme's
// standalone disclosure would add its own summary and branch padding.
class _TreeFolder extends ArcaneDisclosure {
  final OriginalChrome style;
  const _TreeFolder({
    required this.style,
    required super.summary,
    required super.child,
    required super.open,
    super.key,
  }) : super.minimal(showTreeLines: false);

  @override
  State<_TreeFolder> createState() => _TreeFolderState();
}

class _TreeFolderState extends State<_TreeFolder> {
  late bool open = widget.open;

  @override
  Widget build(BuildContext context) => Collection(
    gap: 0,
    children: [
      DisclosureTrigger(
        face: _MarkdownTriggerFace(widget.style, folder: true),
        variant: DisclosureVariant.minimal,
        summary: widget.summary,
        expanded: open,
        showChevron: true,
        onPressed: () => setState(() => open = !open),
      ),
      if (open) widget.child,
    ],
  );
}

class _MarkdownAccordionState extends State<_MarkdownAccordion> {
  late final open = {
    for (final item in widget.items)
      if (item.defaultOpen) item.openKey,
  };

  @override
  Widget build(BuildContext context) {
    final standalone = widget.standalone;
    final style = widget.style;
    final rule = Container(height: 1, color: Color(style.tokens.border));
    final face = _MarkdownTriggerFace(style, grouped: !standalone);
    Widget trigger(ArcaneAccordionItem item) {
      final expanded = open.contains(item.openKey);
      final title = item.customTitle!;
      return DisclosureTrigger(
        face: face,
        variant: DisclosureVariant.minimal,
        showChevron: !standalone,
        expanded: expanded,
        onPressed: () => setState(() {
          if (expanded) {
            open.remove(item.openKey);
          } else {
            open.add(item.openKey);
          }
        }),
        // Expandable keeps an unrotated foreground chevron below the title.
        // Only grouped accordion rows rotate their trailing marker.
        summary: standalone
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title,
                  Container(
                    width: face.iconWidth,
                    height: face.iconHeight,
                    alignment: face.iconTopInset > 0
                        ? Alignment.topCenter
                        : Alignment.center,
                    padding: EdgeInsets.only(top: face.iconTopInset),
                    child: _icon(style, 'chevron-down'),
                  ),
                ],
              )
            : title,
      );
    }

    return Collection(
      gap: 0,
      children: [
        if (!standalone) rule,
        for (final item in widget.items) ...[
          trigger(item),
          if (open.contains(item.openKey))
            Padding(
              padding: EdgeInsets.only(bottom: standalone ? 0 : 16),
              child: item.customContent!,
            ),
          if (!standalone) rule,
        ],
      ],
    );
  }
}

// The ASCII stylesheet uses text cells, including the diamond for catalogue
// entries without a dedicated terminal mark. Keep the inline example names.
Icon _icon(
  OriginalChrome style,
  String name, {
  IconSize size = IconSize.sm,
  bool muted = false,
  String? label,
}) {
  if (style.id == 'ascii') {
    final glyph = switch (name) {
      'settings' => '⚙',
      'book' || 'book-open' => '§',
      'globe' => '◈',
      'activity' => '⚡',
      'panel' || 'columns' => '◫',
      'info' => 'i',
      'clock' => '◷',
      'file-text' => '▤',
      'palette' => '◍',
      'search' => '⌕',
      'chevron-up' => '⌃',
      'chevron-down' => '⌄',
      _ => '◇',
    };
    return Icon(
      glyph,
      size: size.pixels,
      label: label ?? '',
      color: muted ? TextColor.mutedForeground : TextColor.primary,
    );
  }
  final icon = switch (name) {
    'chevron-up' => ArcaneIcon.chevronUp,
    'chevron-down' => ArcaneIcon.chevronDown,
    'clock' => ArcaneIcon.clock,
    'info' => ArcaneIcon.info,
    'rocket' => ArcaneIcon.rocket,
    'settings' => ArcaneIcon.settings,
    'github' => ArcaneIcon.gitFork,
    'book' => ArcaneIcon.book,
    'globe' => ArcaneIcon.globe,
    'activity' => ArcaneIcon.activity,
    'message-circle' => ArcaneIcon.messageCircle,
    'panel' => ArcaneIcon.panelRight,
    'columns' => ArcaneIcon.columns2,
    'book-open' => ArcaneIcon.bookOpen,
    'search' => ArcaneIcon.search,
    'server' => ArcaneIcon.server,
    'palette' => ArcaneIcon.palette,
    'lightbulb' => ArcaneIcon.lightbulb,
    _ => ArcaneIcon.fileText,
  };
  return Icon.catalogue(
    icon,
    size: size,
    label: label,
    tint: Color(muted ? style.tokens.mutedForeground : style.heading),
  );
}
