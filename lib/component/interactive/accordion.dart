import 'package:arcane_jaspr/flutter.dart';

import '../../core/decoration/arcane_decoration.dart';
import '../../core/theme_provider.dart';
import '../../util/style_types/arcane_style_data.dart';

/// Accordion item data model.
class ArcaneAccordionItem {
  /// Keeps the item's open state across rebuilds that reorder, add or remove
  /// items. Defaults to [title].
  final String? id;
  final String title;
  final String content;
  final Widget? customContent;

  /// Optional trigger row content shown in place of [title] (a badge and a
  /// time before the title). [title] stays the plain-text fallback.
  final Widget? customTitle;
  final bool defaultOpen;

  /// Optional category label (displayed as badge in FAQ variant).
  final String? category;

  /// Optional accent color for category badge and chevron (CSS color value).
  final String? accentColor;

  const ArcaneAccordionItem({
    required this.title,
    this.id,
    this.content = '',
    this.customContent,
    this.customTitle,
    this.defaultOpen = false,
    this.category,
    this.accentColor,
  });

  String get openKey => id ?? title;
}

/// Collapsible accordion widget.
///
/// Items open and close natively (`<details>`), and the accordion keeps which
/// ones are open, so a rebuild (live data, a parent's setState) leaves them
/// as the user left them. [ArcaneAccordionItem.defaultOpen] opens an item when
/// it first appears or when it turns on.
class ArcaneAccordion extends StatefulWidget {
  final List<ArcaneAccordionItem> items;
  final bool allowMultiple;
  final bool bordered;

  /// Visual variant of the accordion.
  final AccordionVariant variant;

  /// Default accent color for items without a specific accentColor.
  final String? defaultAccentColor;

  /// Literal, theme-permeable style override (always applied, wins over theme).
  final ArcaneStyleData? styles;

  /// Semantic, theme-interpreted decoration (elevation + theme-specific fields).
  final ArcaneDecoration? decoration;

  const ArcaneAccordion({
    required this.items,
    this.allowMultiple = false,
    this.bordered = false,
    this.variant = AccordionVariant.standard,
    this.defaultAccentColor,
    this.styles,
    this.decoration,
    super.key,
  });

  /// Creates an FAQ-style accordion with category badges and accent colors.
  const ArcaneAccordion.faq({
    required this.items,
    this.allowMultiple = true,
    this.bordered = false,
    this.defaultAccentColor,
    this.styles,
    this.decoration,
    super.key,
  }) : variant = AccordionVariant.faq;

  @override
  State<ArcaneAccordion> createState() => _ArcaneAccordionState();
}

class _ArcaneAccordionState extends State<ArcaneAccordion> {
  final Set<String> _open = <String>{};

  @override
  void initState() {
    super.initState();
    for (final ArcaneAccordionItem item in widget.items) {
      if (item.defaultOpen) _open.add(item.openKey);
    }
  }

  @override
  void didUpdateWidget(ArcaneAccordion oldWidget) {
    super.didUpdateWidget(oldWidget);
    final Set<String> wasDefault = <String>{
      for (final ArcaneAccordionItem item in oldWidget.items)
        if (item.defaultOpen) item.openKey,
    };
    final Set<String> present = <String>{};
    for (final ArcaneAccordionItem item in widget.items) {
      present.add(item.openKey);
      if (item.defaultOpen && !wasDefault.contains(item.openKey)) {
        _open.add(item.openKey);
      }
    }
    _open.retainAll(present);
  }

  void _toggle(int index, bool open) {
    if (index < 0 || index >= widget.items.length) return;
    final String key = widget.items[index].openKey;
    if (_open.contains(key) == open) return;
    setState(() {
      if (open) {
        if (!widget.allowMultiple) _open.clear();
        _open.add(key);
      } else {
        _open.remove(key);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<ArcaneAccordionItem> items = widget.items;
    final Set<int> openItems = <int>{
      for (int i = 0; i < items.length; i++)
        if (_open.contains(items[i].openKey)) i,
    };

    final List<AccordionItemProps> itemProps = items
        .map(
          (ArcaneAccordionItem item) => AccordionItemProps(
            title: item.title,
            content: item.content,
            customContent: item.customContent,
            customTitle: item.customTitle,
            category: item.category,
            accentColor: item.accentColor,
          ),
        )
        .toList();

    return context.renderers.accordion(
      AccordionProps(
        items: itemProps,
        openItems: openItems,
        onToggle: _toggle,
        allowMultiple: widget.allowMultiple,
        bordered: widget.bordered,
        variant: widget.variant,
        defaultAccentColor: widget.defaultAccentColor,
        styles: widget.styles,
        decoration: widget.decoration,
      ),
    );
  }
}

/// FAQ accordion with question/answer pairs.
///
/// Simple wrapper for basic FAQ lists without categories.
/// For FAQ lists with categories and colors, use [ArcaneAccordion.faq].
class ArcaneFaqAccordion extends StatelessWidget {
  final List<({String question, String answer})> faqs;

  const ArcaneFaqAccordion({required this.faqs, super.key});

  @override
  Widget build(BuildContext context) {
    return ArcaneAccordion(
      items: faqs
          .map(
            (faq) =>
                ArcaneAccordionItem(title: faq.question, content: faq.answer),
          )
          .toList(),
      allowMultiple: true,
    );
  }
}
