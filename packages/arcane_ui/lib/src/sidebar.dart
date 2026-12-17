import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/structure.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// A named navigation landmark. Width is capped by the surrounding layout.
class NavigationRegion extends Widget {
  final String label;
  final Widget child;
  final double? width;
  final bool rightSide;
  const NavigationRegion({
    required this.label,
    required this.child,
    this.width,
    this.rightSide = false,
    super.key,
  });
}

/// Shared metadata for buttons and links in navigation regions.
class NavigationAction extends Widget implements ButtonSource {
  @override
  final Button button;
  final Uri? location;
  final String? tooltip;
  final bool tabStop, selected, external;
  final bool? expanded;
  const NavigationAction({
    required this.button,
    this.location,
    this.tooltip,
    this.tabStop = true,
    this.external = false,
    this.selected = false,
    this.expanded,
    super.key,
  });
}

class ArcaneSidebar extends StatefulWidget {
  final List<Widget> children;
  final Widget? header, footer;
  final bool collapsed, showCollapseToggle, rightSide;
  final ValueChanged<bool>? onCollapseChanged;
  final void Function()? onToggleCollapse;
  final bool _controlled;
  bool get isCollapsed => collapsed;
  final ValueChanged<Uri>? onNavigate;
  final double width, collapsedWidth;
  final String label;

  const ArcaneSidebar({
    required this.children,
    this.header,
    this.footer,
    this.collapsed = false,
    this.onCollapseChanged,
    this.width = 280,
    this.collapsedWidth = 64,
    this.showCollapseToggle = true,
    this.rightSide = false,
    this.label = 'Navigation',
    this.onNavigate,
    super.key,
  }) : _controlled = false,
       onToggleCollapse = null,
       assert(width > 0 && width < double.infinity),
       assert(collapsedWidth > 0 && collapsedWidth < double.infinity);

  /// Requests changes from the parent. [onToggleCollapse] takes precedence
  /// over [onCollapseChanged]. Only a new [isCollapsed] changes the layout.
  const ArcaneSidebar.controlled({
    required this.children,
    this.header,
    this.footer,
    bool isCollapsed = false,
    this.onToggleCollapse,
    this.onCollapseChanged,
    this.width = 280,
    this.collapsedWidth = 64,
    this.showCollapseToggle = true,
    this.rightSide = false,
    this.label = 'Navigation',
    this.onNavigate,
    super.key,
  }) : _controlled = true,
       collapsed = isCollapsed,
       assert(width > 0 && width < double.infinity),
       assert(collapsedWidth > 0 && collapsedWidth < double.infinity);
  @override
  State<ArcaneSidebar> createState() => _SidebarState();
}

class _SidebarScope extends InheritedWidget {
  final bool collapsed;
  final ValueChanged<Uri>? navigate;
  final SidebarFace? face;
  final Widget? last;
  const _SidebarScope(
    this.collapsed,
    this.navigate, {
    this.face,
    this.last,
    required super.child,
  });
  static _SidebarScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SidebarScope>();
  @override
  bool updateShouldNotify(_SidebarScope oldWidget) =>
      collapsed != oldWidget.collapsed ||
      navigate != oldWidget.navigate ||
      face?.style != oldWidget.face?.style ||
      face?.colors != oldWidget.face?.colors ||
      last != oldWidget.last;
}

class _SidebarState extends State<ArcaneSidebar> {
  late bool collapsed = widget.collapsed;
  @override
  void didUpdateWidget(ArcaneSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget._controlled || oldWidget.collapsed != widget.collapsed) {
      collapsed = widget.collapsed;
    }
  }

  void toggle(ArcaneSidebar source) {
    if (!mounted || !identical(source, widget)) return;
    final request = source.onToggleCollapse;
    if (request != null) {
      request();
      return;
    }
    final next = !collapsed;
    if (!source._controlled) setState(() => collapsed = next);
    source.onCollapseChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final action = collapsed ? 'Expand sidebar' : 'Collapse sidebar';
    final face = SidebarFace.resolve(context.theme);
    final items = <Widget>[
      if (w.showCollapseToggle)
        NavigationAction(
          expanded: !collapsed,
          tooltip: action,
          button: Button.outline(
            icon: collapsed != w.rightSide
                ? ArcaneIcon.chevronRight()
                : ArcaneIcon.chevronLeft(),
            label: collapsed ? null : action,
            semanticLabel: action,
            onPressed:
                w._controlled &&
                    w.onToggleCollapse == null &&
                    w.onCollapseChanged == null
                ? null
                : () => toggle(w),
            fullWidth: true,
            size: ButtonSize.sm,
          ),
        ),
      ...w.children,
    ];
    return NavigationRegion(
      width: collapsed ? w.collapsedWidth : w.width,
      rightSide: w.rightSide,
      label: w.label,
      child: _SidebarScope(
        collapsed,
        w.onNavigate,
        face: face,
        last: w.children.lastOrNull,
        child:
            face?.panel(w, items, collapsed) ??
            Collection(gap: 8, children: [?w.header, ...items, ?w.footer]),
      ),
    );
  }
}

class ArcaneSidebarGroup extends StatelessWidget {
  final String? label;
  final List<Widget> children;
  final bool collapsed;
  const ArcaneSidebarGroup({
    this.label,
    required this.children,
    this.collapsed = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final scope = _SidebarScope.of(context);
    final compact = collapsed || (scope?.collapsed ?? false);
    final group = Collection(
      gap: 4,
      children: [
        if (label != null && !compact) Text(label!, muted: true),
        ...children,
      ],
    );
    return _SidebarScope(
      compact,
      scope?.navigate,
      face: scope?.face,
      last: children.lastOrNull,
      child: group,
    );
  }
}

class ArcaneSidebarItem extends StatelessWidget {
  final String label;
  final ArcaneGlyph? icon;
  final VoidCallback? onTap;
  final String? href, badge, tooltip;
  final bool selected, disabled, collapsed, tabStop, isExternal;
  const ArcaneSidebarItem({
    required this.label,
    this.icon,
    this.onTap,
    this.href,
    this.selected = false,
    this.disabled = false,
    this.badge,
    this.collapsed = false,
    this.tooltip,
    this.tabStop = true,
    this.isExternal = false,
    super.key,
  });

  Uri? get destination =>
      disabled || onTap != null ? null : linkDestination(href);

  @override
  NavigationAction build(BuildContext context) {
    final scope = _SidebarScope.of(context);
    final compact = collapsed || (scope?.collapsed ?? false);
    final name = badge == null ? label : '$label ($badge)';
    final uri = destination;
    final navigate = scope?.navigate;
    final action = onTap ?? linkAction(context, uri, label, navigate: navigate);
    final face = scope?.face;
    final button = Button(
      variant: selected ? ButtonVariant.primary : ButtonVariant.ghost,
      label: compact ? null : name,
      semanticLabel: name,
      icon: icon ?? (compact ? ArcaneIcon.fileText() : null),
      disabled: disabled,
      fullWidth: true,
      size: ButtonSize.sm,
      onPressed: action,
      onNavigate: isExternal ? null : navigate,
    );
    return NavigationAction(
      location: uri,
      external: isExternal,
      tabStop: tabStop,
      selected: selected,
      tooltip: tooltip ?? (compact ? name : null),
      button: face == null
          ? button
          : SidebarButton(
              face,
              button,
              selected: selected,
              last: identical(scope?.last, this),
            ),
    );
  }
}

class ArcaneSidebarExpanded extends StatelessWidget {
  final List<Widget> children;
  const ArcaneSidebarExpanded({required this.children, super.key});
  @override
  Widget build(BuildContext context) =>
      _SidebarScope.of(context)?.collapsed == true
      ? const SizedBox.shrink()
      : Collection(gap: 4, children: children);
}

class ArcaneSidebarCollapsed extends StatelessWidget {
  final List<Widget> children;
  const ArcaneSidebarCollapsed({required this.children, super.key});
  @override
  Widget build(BuildContext context) =>
      _SidebarScope.of(context)?.collapsed == true
      ? Collection(gap: 4, children: children)
      : const SizedBox.shrink();
}

class ArcaneSidebarSeparator extends StatelessWidget {
  const ArcaneSidebarSeparator({super.key});
  @override
  Widget build(BuildContext context) => const ArcaneSeparator();
}

class ArcaneSidebarSubMenu extends StatefulWidget {
  final String label;
  final ArcaneGlyph? icon;
  final List<Widget> children;
  final bool defaultOpen, collapsed;
  final String? badge;
  const ArcaneSidebarSubMenu({
    required this.label,
    required this.children,
    this.icon,
    this.defaultOpen = false,
    this.collapsed = false,
    this.badge,
    super.key,
  });
  @override
  State<ArcaneSidebarSubMenu> createState() => _SubMenuState();
}

class _SubMenuState extends State<ArcaneSidebarSubMenu> {
  late bool open = widget.defaultOpen;
  @override
  Widget build(BuildContext context) {
    final w = widget;
    final scope = _SidebarScope.of(context);
    final compact = w.collapsed || (scope?.collapsed ?? false);
    final name = w.badge == null ? w.label : '${w.label} (${w.badge})';
    final arrow = open ? ArcaneIcon.chevronDown() : ArcaneIcon.chevronRight();
    return Collection(
      gap: 4,
      children: [
        NavigationAction(
          expanded: open,
          tooltip: compact ? name : null,
          button: Button.outline(
            semanticLabel: name,
            label: compact ? null : name,
            icon: compact ? w.icon ?? arrow : arrow,
            size: ButtonSize.sm,
            iconPosition: ButtonIconPosition.trailing,
            fullWidth: true,
            onPressed: () => setState(() => open = !open),
          ),
        ),
        if (open)
          _SidebarScope(
            compact,
            scope?.navigate,
            face: scope?.face,
            last: w.children.lastOrNull,
            child: Collection(gap: 4, children: w.children),
          ),
      ],
    );
  }
}

class ArcaneSidebarSection extends StatelessWidget {
  final String label;
  final ArcaneGlyph? icon;
  final List<Widget> children;
  const ArcaneSidebarSection({
    required this.label,
    required this.children,
    this.icon,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Collection(
    gap: 6,
    children: [
      if (_SidebarScope.of(context)?.collapsed != true)
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [?icon, Text(label, heading: true)],
        ),
      ...children,
    ],
  );
}

/// Represents a heading entry for the table of contents.
class TocEntry {
  /// The unique ID for the heading (used for anchor links).
  final String id;

  /// The display text of the heading.
  final String text;

  /// The depth level (1-6 corresponding to h1-h6).
  final int depth;

  /// Child entries for nested headings.
  final List<TocEntry> children;

  const TocEntry({
    required this.id,
    required this.text,
    required this.depth,
    this.children = const [],
  });

  /// Create a TocEntry from a map (for JSON deserialization).
  factory TocEntry.fromJson(Map<String, dynamic> json) {
    return TocEntry(
      id: json['id'] as String,
      text: json['text'] as String,
      depth: json['depth'] as int? ?? 2,
      children:
          (json['children'] as List<dynamic>?)
              ?.map((dynamic e) => TocEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  /// Convert to JSON map.
  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'depth': depth,
    'children': children.map((TocEntry e) => e.toJson()).toList(),
  };
}

/// Supply onNavigate to connect a heading to a scroll controller or router.
/// Without it, the web host emits document fragment links.
class ArcaneToc extends StatelessWidget {
  final List<TocEntry> entries;
  final String title;
  final bool showTreeLines;
  final Widget? customContent;
  final ValueChanged<String>? onNavigate;
  final String? activeId;
  const ArcaneToc({
    this.entries = const [],
    this.title = 'On this page',
    this.showTreeLines = true,
    this.customContent,
    this.onNavigate,
    this.activeId,
    super.key,
  });
  const ArcaneToc.custom({
    required Widget content,
    String title = 'On this page',
    bool showTreeLines = true,
    Key? key,
  }) : this(
         customContent: content,
         title: title,
         showTreeLines: showTreeLines,
         key: key,
       );

  Iterable<Widget> links(List<TocEntry> nodes, int level) sync* {
    for (final node in nodes) {
      yield Padding(
        padding: EdgeInsets.only(left: 12.0 * level.clamp(0, 5)),
        child: ArcaneSidebarItem(
          label: node.text,
          selected: node.id == activeId,
          href: Uri(fragment: node.id).toString(),
          onTap: onNavigate == null ? null : () => onNavigate!(node.id),
          icon: showTreeLines && level > 0
              ? ArcaneIcon.cornerDownRight()
              : null,
        ),
      );
      yield* links(node.children, level + 1);
    }
  }

  @override
  Widget build(BuildContext context) => NavigationRegion(
    label: title,
    child: _SidebarScope(
      false,
      null,
      child: Collection(
        gap: 4,
        children: [
          Text(title, heading: true),
          if (customContent != null) customContent! else ...links(entries, 0),
        ],
      ),
    ),
  );
}

/// An anchored navigation panel. Content may include arbitrary shared widgets.
class ArcaneNavDropdown extends Widget {
  final String label;
  final double width;
  final Widget content;
  final bool alignRight;
  final ValueChanged<Uri>? onNavigate;
  const ArcaneNavDropdown({
    required this.label,
    required this.width,
    required this.content,
    this.alignRight = false,
    this.onNavigate,
    super.key,
  }) : assert(width > 0 && width < double.infinity);

  Button trigger(VoidCallback toggle) => Button.outline(
    label: label,
    icon: ArcaneIcon.chevronDown(),
    iconPosition: ButtonIconPosition.trailing,
    onPressed: toggle,
  );

  Widget panel(VoidCallback close) {
    final navigate = onNavigate;
    return _SidebarScope(
      false,
      navigate == null
          ? null
          : (uri) {
              close();
              navigate(uri);
            },
      child: content,
    );
  }
}

class ArcaneDropdownSectionHeader extends StatelessWidget {
  final String title;
  const ArcaneDropdownSectionHeader({required this.title, super.key});
  @override
  Widget build(BuildContext context) => Text(title, heading: true);
}

class ArcaneDropdownDivider extends StatelessWidget {
  const ArcaneDropdownDivider({super.key});
  @override
  Widget build(BuildContext context) => const ArcaneSeparator();
}

enum ArcaneDropdownItemStyle { simple, compact }

class ArcaneDropdownItem extends StatelessWidget {
  final String label, href;
  final ArcaneGlyph icon;
  final String? description;
  final bool isExternal;
  final ArcaneDropdownItemStyle variant;
  const ArcaneDropdownItem({
    required this.label,
    required this.href,
    required this.icon,
    this.description,
    this.isExternal = false,
    this.variant = ArcaneDropdownItemStyle.simple,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final compact = variant == ArcaneDropdownItemStyle.compact;
    return Collection(
      gap: compact ? 2 : 6,
      children: [
        ArcaneSidebarItem(
          label: label,
          icon: compact ? icon.sized(IconSize.sm) : icon,
          href: href,
          tooltip: description,
          isExternal: isExternal,
        ),
        if (!compact && description != null) Text(description!, muted: true),
      ],
    );
  }
}
