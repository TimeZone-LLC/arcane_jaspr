import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/disclosure.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/layout.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/sidebar.dart';
import 'package:arcane_ui/src/widgets.dart';

class Expander extends StatelessWidget {
  final Widget header;
  final Widget child;
  final bool open;

  const Expander({
    required this.header,
    required this.child,
    this.open = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) =>
      ArcaneDisclosure(summary: header, child: child, open: open);
}

class CenterBody extends StatelessWidget {
  final ArcaneGlyph? icon;
  final IconData? iconData;
  final String? message;
  final String? actionText;
  final void Function()? onActionPressed;
  final Widget? child;

  const CenterBody({
    this.icon,
    this.iconData,
    this.message,
    this.actionText,
    this.onActionPressed,
    this.child,
    super.key,
  }) : assert(
         icon != null || iconData != null || message != null || child != null,
       );

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 16,
      children: <Widget>[
        ?icon,
        if (icon == null && iconData != null) iconData!(size: IconSize.xl2),
        if (message != null)
          Text.bodyLarge(message!, textAlign: TextAlign.center),
        ?child,
        if (actionText != null)
          Button.secondary(onPressed: onActionPressed, label: actionText!),
      ],
    ),
  );
}

class Tile extends StatelessWidget {
  final ArcaneGlyph? leading;
  final String? titleText;
  final String? subtitleText;
  final void Function()? onPressed;
  final String? href;
  final bool selected;
  final bool disabled;

  const Tile({
    this.leading,
    this.titleText,
    this.subtitleText,
    this.onPressed,
    this.href,
    this.selected = false,
    this.disabled = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ArcaneSidebarItem(
    label: titleText == null && subtitleText == null
        ? (leading?.description ?? 'Item')
        : [?titleText, ?subtitleText].join(' - '),
    icon: leading,
    href: href,
    selected: selected,
    disabled: disabled,
    onTap: onPressed,
  );
}

class CardSection extends StatelessWidget {
  final Widget? leading;
  final Widget? trailing;
  final Widget? title;
  final Widget? subtitle;
  final String? titleText;
  final String? subtitleText;
  final List<Widget> children;
  final void Function()? onPressed;

  const CardSection({
    this.leading,
    this.trailing,
    this.title,
    this.subtitle,
    this.titleText,
    this.subtitleText,
    this.children = const <Widget>[],
    this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final name =
        titleText ?? (title is Text ? (title as Text).data : 'details');
    return Card(
      child: Section(
        title: title,
        subtitle: subtitle,
        titleText: titleText,
        subtitleText: subtitleText,
        trailing: trailing,
        showDivider: children.isNotEmpty,
        children: [
          ?leading,
          ...children,
          if (onPressed != null)
            Button.outline(
              label: 'Open',
              semanticLabel: 'Open $name',
              onPressed: onPressed,
            ),
        ],
      ),
    );
  }
}

enum BarBackButtonMode { always, never, auto }

class Bar extends StatelessWidget {
  final List<Widget> trailing;
  final List<Widget> leading;
  final Widget? child;
  final Widget? title;
  final Widget? barHeader;
  final Widget? barFooter;
  final String? titleText;
  final String? headerText;
  final String? subtitleText;
  final Widget? header;
  final Widget? subtitle;
  final bool trailingExpanded;
  final bool centerTitle;
  final BarBackButtonMode backButton;
  final void Function()? onBack;

  const Bar({
    this.trailing = const <Widget>[],
    this.leading = const <Widget>[],
    this.child,
    this.title,
    this.barHeader,
    this.barFooter,
    this.titleText,
    this.headerText,
    this.subtitleText,
    this.header,
    this.subtitle,
    this.trailingExpanded = false,
    this.centerTitle = false,
    this.backButton = BarBackButtonMode.never,
    this.onBack,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final before = [
      if (backButton != BarBackButtonMode.never && onBack != null)
        Button.ghost(
          icon: ArcaneIcon.chevronLeft(),
          semanticLabel: 'Back',
          onPressed: onBack,
        ),
      ...leading,
    ];
    final titleBlock =
        child ??
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: centerTitle
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          spacing: 4,
          children: [
            if (header != null)
              header!
            else if (headerText != null)
              Text.label(headerText!),
            if (title != null)
              title!
            else if (titleText != null)
              Text.heading3(titleText!),
            if (subtitle != null)
              subtitle!
            else if (subtitleText != null)
              Text.bodySmall(subtitleText!),
          ],
        );
    final actions = ArcaneToolbar(
      mainAxisAlignment: MainAxisAlignment.end,
      children: trailing,
    );
    return Collection(
      gap: 8,
      children: [
        ?barHeader,
        ResponsiveBuilder(
          builder: (_, size) => size == WidthClass.compact
              ? Collection(
                  gap: 8,
                  children: [
                    if (before.isNotEmpty) ArcaneToolbar(children: before),
                    titleBlock,
                    if (trailing.isNotEmpty) actions,
                  ],
                )
              : Row(
                  spacing: 8,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (before.isNotEmpty)
                      Flexible(child: ArcaneToolbar(children: before)),
                    Expanded(flex: 2, child: titleBlock),
                    if (trailing.isNotEmpty)
                      trailingExpanded
                          ? Expanded(child: actions)
                          : Flexible(child: actions),
                  ],
                ),
        ),
        ?barFooter,
      ],
    );
  }
}
