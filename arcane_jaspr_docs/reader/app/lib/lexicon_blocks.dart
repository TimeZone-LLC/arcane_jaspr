import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:markdown/markdown.dart' as md;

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
  Widget linked(Widget child) {
    final href = attrs['href'];
    if (href == null || link == null) return child;
    return link(heading.isEmpty ? href : heading, href, child);
  }

  Widget content(md.Element item, [TextStyle? textStyle]) {
    final nodes = item.children ?? const <md.Node>[];
    if (nodes case [md.Element(tag: 'p', children: [md.Text text])]) {
      return Text(
        text.textContent,
        style: textStyle ?? body.copyWith(fontSize: 14.4, height: 1.55),
      );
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
      final decoration =
          attrs.containsKey('href') &&
              const {'minimalism', 'shadcn', 'neubrutalism'}.contains(style.id)
          ? TextDecoration.underline
          : null;
      return linked(
        Padding(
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
                    child: Icon.catalogue(_icon(name), tint: muted.color),
                  ),
                ),
              Expanded(
                child: column([
                  if (resource && attrs['label'] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        attrs['label']!.toUpperCase(),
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
                      decoration: decoration,
                    ),
                  ),
                  if (children.isNotEmpty && (tile || resource))
                    const SizedBox(height: 5.6),
                  if (children.isNotEmpty)
                    content(
                      node,
                      muted.copyWith(
                        fontSize: tile || resource ? 13.76 : 14.4,
                        height: 1.5,
                        decoration: decoration,
                      ),
                    ),
                ]),
              ),
            ],
          ),
        ),
      );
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
          Container(width: 64, height: 61, color: color),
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
                Text(
                  value,
                  style: muted.copyWith(fontSize: 12.48, height: 1.2),
                ),
                if (attrs.containsKey('value') && children.isNotEmpty)
                  content(node),
              ], gap: 3.84),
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
              if (location != null) label(location.toUpperCase()),
              if (attrs['type'] case final String type) label(type, type: true),
              if (attrs['required'] == 'true')
                label('REQUIRED', color: const Color(0xffef4444)),
            ],
          ),
          if (children.isNotEmpty)
            content(node, muted.copyWith(fontSize: 13.92, height: 1.55)),
        ], gap: 8),
      );
    case 'IconRow':
    case 'BadgeRow':
      return Wrap(
        spacing: 8,
        runSpacing: 6,
        children: items.map(nested).toList(),
      );
    case 'Icon':
      final name = attrs['name'] ?? node.textContent;
      return Icon.catalogue(
        _icon(name),
        label: name,
        tint: ink,
        size: attrs['size'] == 'sm' ? IconSize.sm : IconSize.md,
      );
    case 'Badge':
      return ArcaneStatusBadge(
        label: node.textContent,
        showDot: false,
        status: switch (attrs['color']) {
          'danger' => StatusType.error,
          'warning' => StatusType.warning,
          'success' => StatusType.success,
          _ => StatusType.info,
        },
      );
    case 'Tooltip':
      return ArcaneTooltip(
        text: attrs['tip'] ?? '',
        child: Text(node.textContent, style: body),
      );
    case 'Panel':
    case 'Banner':
    case 'Update':
      final icon = switch (kind) {
        'Banner' => ArcaneIcon.info,
        'Update' => ArcaneIcon.clock,
        _ => attrs['icon'] == null ? null : _icon(attrs['icon']!),
      };
      return linked(
        column([
          rule,
          Padding(
            padding: EdgeInsets.symmetric(
              vertical: kind == 'Panel' ? 15.2 : 13.6,
            ),
            child: column([
              Row(
                spacing: 8,
                children: [
                  if (icon != null)
                    Icon.catalogue(icon, size: IconSize.sm, tint: ink),
                  Expanded(
                    child: Text(
                      heading,
                      style: small.copyWith(fontSize: 14.4, height: 1.2),
                    ),
                  ),
                  if (attrs['date'] case final String date)
                    Text(date, style: muted.copyWith(fontSize: 12.48)),
                ],
              ),
              content(node, muted.copyWith(fontSize: 14.4, height: 1.55)),
            ], gap: 8),
          ),
          rule,
        ]),
      );
    case 'View':
    case 'Frame':
    case 'CodeGroup':
      return column([
        if (heading.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              kind == 'View' ? heading : heading.toUpperCase(),
              style: small.copyWith(fontSize: kind == 'View' ? 13.76 : 12.48),
            ),
          ),
        rule,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14.4),
          child: blocks(children),
        ),
        rule,
        if (attrs['caption'] case final String caption)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9.6),
            child: Text(
              caption,
              style: muted.copyWith(fontSize: 13.12, height: 1.45),
            ),
          ),
      ]);
    case 'Tabs':
      final index = items.toList().indexWhere(
        (item) => item.attributes['value'] == attrs['defaultValue'],
      );
      return ArcaneTabs(
        key: ValueKey(node),
        label: attrs['label'] ?? 'Tabs',
        initialIndex: index < 0 ? 0 : index,
        tabs: [
          for (final (i, item) in items.indexed)
            ArcaneTabItem(
              label:
                  item.attributes['label'] ??
                  item.attributes['value'] ??
                  'Tab ${i + 1}',
              content: content(item),
            ),
        ],
      );
    case 'AccordionGroup':
    case 'Accordion':
    case 'Expandable':
      return ArcaneAccordion(
        key: ValueKey(node),
        allowMultiple: true,
        items: [
          for (final (i, item)
              in (kind == 'AccordionGroup' ? items : [node]).indexed)
            ArcaneAccordionItem(
              id: '$i',
              title: item.attributes['title'] ?? 'Details',
              defaultOpen: item.attributes['defaultOpen'] == 'true',
              customContent: content(item),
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
      // Minimal disclosures already provide 8px vertical padding on simple
      // styles and 14px on Neubrutalism. The latter also pads the content.
      final inset = bold
          ? 0.0
          : neon || ascii
          ? 8.8
          : .8;
      return ArcaneDisclosure.minimal(
        key: ValueKey(node),
        showTreeLines: false,
        summary: Padding(
          padding: EdgeInsets.symmetric(vertical: inset, horizontal: 11.2),
          child: Text(
            attrs['name'] ?? attrs['title'] ?? 'Folder',
            style: title.copyWith(
              fontSize: 13.92,
              height: bold ? 1.25 : style.bodyLineHeight / 13.92,
            ),
          ),
        ),
        open: attrs['defaultOpen'] == 'true',
        child: Padding(
          padding: bold
              ? EdgeInsets.zero
              : EdgeInsets.only(
                  right: 9.6,
                  bottom:
                      9.6 +
                      (ascii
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
        padding: const EdgeInsets.fromLTRB(8.8, 6.72, 8.8, 12.32),
        child: column([
          Row(
            spacing: 6.08,
            children: [
              SizedBox(
                width: 16,
                height: style.bodyLineHeight,
                child: Center(
                  child: Icon.catalogue(
                    ArcaneIcon.fileText,
                    size: IconSize.sm,
                    tint: ink,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  attrs['name'] ?? attrs['label'] ?? attrs['title'] ?? '',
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
      final (icon, accent) = switch (kind) {
        'Tip' || 'Check' => (ArcaneIcon.lightbulb, colors.success),
        'Warning' => (ArcaneIcon.triangleAlert, colors.warning),
        'Caution' => (ArcaneIcon.octagonAlert, colors.destructive),
        'Important' => (ArcaneIcon.circleAlert, colors.primary),
        _ => (ArcaneIcon.info, colors.info),
      };
      final label = attrs['title'] ?? '';
      // In a GitHub alert, adjacent paragraph margins collapse. A rich
      // callout has a separate title row and a padded content region.
      final gap = rich
          ? 10.4
          : switch (style.id) {
              'minimalism' || 'shadcn' => 20.0,
              'neon' => 16.0,
              _ => 8.0,
            };
      final header = Text(
        label.isEmpty ? kind : label,
        transform: rich ? null : TextTransform.uppercase,
        style: title.copyWith(
          fontFamily: brutal ? style.headingFont : style.bodyFont,
          fontWeight: brutal ? FontWeight.w900 : FontWeight.w700,
          fontSize: 14,
          height: rich ? 1.25 : 1.55,
        ),
      );
      final inner = column([
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: rich ? 8 : 7.2,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: Center(
                child: Icon.catalogue(
                  icon,
                  size: IconSize.sm,
                  label: label.isEmpty || label == kind ? null : kind,
                  tint: Color(accent),
                ),
              ),
            ),
            Expanded(child: column([header])),
          ],
        ),
        if (children.isNotEmpty)
          content(
            node,
            (rich && colors.isDark ? muted : body).copyWith(
              fontSize: 14,
              height: rich ? 1.625 : 1.55,
            ),
          ),
      ], gap: gap);
      if (brutal) {
        final edge = Color(style.controlBorder);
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

IconData _icon(String name) => switch (name) {
  'rocket' => ArcaneIcon.rocket,
  'settings' => ArcaneIcon.settings,
  'github' => ArcaneIcon.github,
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
