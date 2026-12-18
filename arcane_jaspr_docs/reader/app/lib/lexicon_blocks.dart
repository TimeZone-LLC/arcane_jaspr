import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:markdown/markdown.dart' as md;

/// Render the multi-part documentation examples using the same controls as
/// the component demos. Body content still goes through the article renderer.
Widget lexiconBlock(
  md.Element node,
  OriginalChrome style,
  TextStyle body,
  Widget Function(List<md.Node>) blocks, {
  required double viewportWidth,
  Widget Function(String, String, Widget)? link,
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
    return blocks(nodes);
  }

  switch (kind) {
    case 'CardGroup':
    case 'Tiles':
    case 'ResourceGrid':
    case 'FieldGroup':
    case 'Color':
      return column([
        for (final (i, item) in items.indexed) ...[
          if (i > 0) rule,
          nested(item),
        ],
      ]);
    case 'Card':
    case 'Tile':
    case 'Resource':
      final tile = kind == 'Tile';
      return linked(
        Padding(
          padding: EdgeInsets.symmetric(vertical: tile ? 14.4 : 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              if (attrs['icon'] case final String name)
                SizedBox(
                  width: 24,
                  child: Icon.catalogue(_icon(name), tint: ink),
                ),
              Expanded(
                child: column([
                  if (kind == 'Resource' && attrs['label'] != null)
                    Text(attrs['label']!.toUpperCase(), style: small),
                  Text(
                    heading,
                    style: title.copyWith(fontSize: tile ? 15.04 : 15.68),
                  ),
                  if (children.isNotEmpty)
                    content(
                      node,
                      muted.copyWith(
                        fontSize: tile ? 13.76 : 14.4,
                        height: 1.5,
                      ),
                    ),
                ], gap: tile ? 5.6 : 0),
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
    case 'ParamField':
    case 'ResponseField':
      final endpoint = kind == 'Endpoint';
      final location = const [
        'query',
        'body',
        'path',
        'header',
        'cookie',
      ].where(attrs.containsKey).firstOrNull;
      Widget label(String text, {bool type = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.72, vertical: 3.52),
        child: Text(
          text,
          style: type
              ? muted.copyWith(fontSize: 11.84, height: 1)
              : small.copyWith(height: 1),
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
              if (endpoint) label(attrs['method'] ?? 'GET'),
              Text(
                endpoint
                    ? attrs['path'] ?? node.textContent
                    : attrs[location] ?? attrs['name'] ?? heading,
                style: small.copyWith(fontSize: 14.24, height: 1.75),
              ),
              if (!endpoint && location != null) label(location.toUpperCase()),
              if (attrs['type'] case final String type) label(type, type: true),
              if (attrs['required'] == 'true') label('REQUIRED'),
            ],
          ),
          if (!endpoint && children.isNotEmpty)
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
      return column([
        for (final (i, item) in items.indexed)
          Row(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Color(style.tokens.muted),
                  borderRadius: Radius.sm,
                ),
                child: Text(
                  '${i + 1}',
                  style: title.copyWith(color: Color(style.tokens.foreground)),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 5.6, bottom: 13.6),
                  child: column([
                    if (item.attributes['title'] case final String heading)
                      Text(heading, style: title),
                    content(item),
                  ], gap: 6.4),
                ),
              ),
            ],
          ),
      ], gap: 14.4);
    case 'Tree':
    case 'Tree.Folder':
      final branch = column([for (final item in items) nested(item)], gap: 4.8);
      if (kind == 'Tree') return branch;
      return ArcaneDisclosure.minimal(
        key: ValueKey(node),
        summary: Text(
          attrs['name'] ?? attrs['title'] ?? 'Folder',
          style: title,
        ),
        open: attrs['defaultOpen'] == 'true',
        child: Padding(
          padding: const EdgeInsets.only(left: 24, bottom: 10),
          child: branch,
        ),
      );
    case 'Tree.File':
      return Row(
        spacing: 8,
        children: [
          Icon.catalogue(ArcaneIcon.fileText, size: IconSize.sm, tint: ink),
          Expanded(
            child: Text(
              attrs['name'] ?? attrs['title'] ?? '',
              style: body.copyWith(fontSize: 14),
            ),
          ),
        ],
      );
    default:
      final icon = switch (kind) {
        'Tip' || 'Check' => ArcaneIcon.lightbulb,
        'Warning' => ArcaneIcon.triangleAlert,
        'Caution' => ArcaneIcon.octagonAlert,
        'Important' => ArcaneIcon.circleAlert,
        _ => ArcaneIcon.info,
      };
      final label = attrs['title'] ?? '';
      return column([
        rule,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14.4),
          child: column([
            Row(
              spacing: 8,
              children: [
                Icon.catalogue(
                  icon,
                  label: label.isEmpty || label == kind ? null : kind,
                  tint: ink,
                ),
                Expanded(
                  child: Text(
                    label.isEmpty ? kind : label,
                    style: title.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            if (children.isNotEmpty) content(node),
          ], gap: 10.4),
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
