import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/menu.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/widgets.dart';

class PopupMenu extends StatelessWidget {
  final Widget child;
  final List<ArcaneMenuItem> items;
  const PopupMenu({required this.child, required this.items, super.key});

  @override
  Widget build(BuildContext context) =>
      ArcaneDropdownMenu(trigger: child, items: items);
}

class IconButtonMenu extends StatelessWidget {
  final IconData icon;
  final List<ArcaneMenuItem> items;
  final String? semanticLabel;
  const IconButtonMenu({
    required this.icon,
    required this.items,
    this.semanticLabel,
    super.key,
  });
  @override
  Widget build(BuildContext context) => ArcaneDropdownMenu(
    items: items,
    trigger: Button.ghost(
      icon: icon(size: IconSize.md),
      size: ButtonSize.icon,
      semanticLabel: semanticLabel ?? 'More actions',
    ),
  );
}

class TextButtonMenu extends PopupMenu {
  const TextButtonMenu({required super.child, required super.items, super.key});
}

class OutlineButtonMenu extends StatelessWidget {
  final String label;
  final List<ArcaneMenuItem> items;
  const OutlineButtonMenu({
    required this.label,
    required this.items,
    super.key,
  });
  @override
  Widget build(BuildContext context) => ArcaneDropdownMenu(
    items: items,
    trigger: Button.outline(label: label),
  );
}

class DeleteIconButton extends StatelessWidget implements ButtonSource {
  final VoidCallback? onPressed;
  const DeleteIconButton({this.onPressed, super.key});
  IconButton get _icon => IconButton.destructive(
    icon: ArcaneIcon.trash2(),
    tooltip: 'Delete',
    onPressed: onPressed,
  );
  @override
  Button get button => _icon.button;
  @override
  Widget build(BuildContext context) => _icon;
}

class DeleteMenuButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  const DeleteMenuButton({this.onPressed, this.label = 'Delete', super.key});
  @override
  Widget build(BuildContext context) => IconButtonMenu(
    icon: ArcaneIcon.moreHorizontal,
    items: [
      MenuItemAction(
        label: label,
        destructive: true,
        onSelect: onPressed,
        icon: ArcaneIcon.trash2(),
      ),
    ],
  );
}

class ArcaneMenubarMenu {
  final String label;
  final List<ArcaneMenuItem> items;
  const ArcaneMenubarMenu({required this.label, required this.items});
}

/// Each trigger is a separate keyboard stop. Wrap onto additional lines
/// instead of clipping commands when text is enlarged.
class ArcaneMenubar extends StatelessWidget {
  final List<ArcaneMenubarMenu> menus;
  final int? openMenuIndex;
  final ValueChanged<int?>? onMenuChange;

  const ArcaneMenubar({
    required this.menus,
    this.openMenuIndex,
    this.onMenuChange,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final id = context.theme.controls?.buttonStyle;
    final palette = context.theme.colors.roles;
    final classic = id == ButtonStyleId.win95,
        ascii = id == ButtonStyleId.ascii,
        neon = id == ButtonStyleId.neon;
    final modern = id == ButtonStyleId.shadcn || id == ButtonStyleId.minimalism;
    final brutal = id == ButtonStyleId.neubrutalism;
    final items = [
      for (final (index, menu) in menus.indexed)
        ArcaneDropdownMenu(
          inMenubar: true,
          isOpen: onMenuChange == null && openMenuIndex == null
              ? null
              : openMenuIndex == index,
          onOpenChange: (open) {
            // A late dismissal from a sibling must not clear its replacement.
            if (open || openMenuIndex == index) {
              onMenuChange?.call(open ? index : null);
            }
          },
          trigger: Button.ghost(label: menu.label),
          items: menu.items,
        ),
    ];
    if (neon) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in items)
            Container(
              constraints: const BoxConstraints(minHeight: 25.6),
              child: item,
            ),
        ],
      );
    }
    final group = Wrap(
      spacing: classic
          ? 0
          : ascii
          ? 5.78
          : 4,
      runSpacing: 4,
      children: items,
    );
    if (id == null || palette == null || ascii) return group;
    if (classic) {
      // The command bar uses the thin raised edge, unlike the pop-up panel.
      return Container(
        color: Color(palette.isDark ? 0xff1c1c1c : 0xff808080),
        padding: const EdgeInsets.only(right: 1, bottom: 1),
        child: Container(
          color: Color(palette.isDark ? 0xff8e8e8e : 0xffffffff),
          padding: const EdgeInsets.only(left: 1, top: 1),
          child: Container(color: Color(palette.card), child: group),
        ),
      );
    }
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 4,
        vertical: modern || brutal ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: modern ? Color(palette.background) : null,
        borderRadius: id == ButtonStyleId.shadcn ? Radius.md : Radius.none,
        boxShadow: id == ButtonStyleId.shadcn
            ? const [
                BoxShadow(color: Color(0x0d000000), offsetY: 1, blurRadius: 2),
              ]
            : null,
        border: brutal
            ? Border.all(
                color: Color(palette.isDark ? 0xff080808 : 0xff000000),
                width: 2,
              )
            : modern
            ? Border.all(color: Color(palette.border))
            : null,
      ),
      child: group,
    );
  }
}

class ArcaneMegaMenuSection {
  final String? title;
  final List<ArcaneMenuItem> items;
  const ArcaneMegaMenuSection({this.title, required this.items});
}

class ArcaneMegaMenu extends StatelessWidget {
  final String label;
  final List<ArcaneMegaMenuSection> sections;
  final Widget? footer;
  const ArcaneMegaMenu({
    required this.label,
    required this.sections,
    this.footer,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final entries = <ArcaneMenuItem>[];
    for (final section in sections) {
      if (section.items.isEmpty) continue;
      if (entries.isNotEmpty) entries.add(const MenuItemSeparator());
      if (section.title != null) {
        entries.add(MenuItemLabel(label: section.title!));
      }
      entries.addAll(section.items);
    }
    return ArcaneDropdownMenu(
      trigger: Button.ghost(
        label: label,
        icon: ArcaneIcon.chevronDown(),
        iconPosition: ButtonIconPosition.trailing,
      ),
      width: 420,
      items: entries,
      footer: footer,
    );
  }
}
