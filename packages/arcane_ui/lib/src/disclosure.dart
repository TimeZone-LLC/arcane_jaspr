import 'dart:convert';

import 'package:arcane_ui/disclosure_face.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/feedback.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

enum DisclosureVariant { default_, minimal, bordered, filled }

/// A host button with an accessible expanded state.
class DisclosureTrigger extends Widget {
  final Widget summary;
  final DisclosureFace? face;
  final Color? chevronColor;
  int chevronInk(Palette palette) {
    final color = chevronColor;
    return color == null || color.alpha != 255
        ? palette.ink
        : palette.textInk(color.value);
  }

  final bool expanded, showChevron;
  final VoidCallback onPressed;
  final DisclosureVariant variant;
  const DisclosureTrigger({
    required this.summary,
    this.face,
    required this.expanded,
    required this.onPressed,
    required this.variant,
    required this.showChevron,
    this.chevronColor,
    super.key,
  });
}

/// Keeps the expanded child mounted when the connector visibility changes.
class DisclosureContent extends Widget {
  final Widget child;
  final bool showTreeLines;
  const DisclosureContent({
    required this.child,
    required this.showTreeLines,
    super.key,
  });
}

class ArcaneDisclosure extends StatefulWidget {
  final Widget summary, child;
  final bool open, showChevron, showTreeLines;
  final bool _accordion;
  final Color? chevronColor;
  final DisclosureVariant variant;
  final ValueChanged<bool>? onOpenChange;
  const ArcaneDisclosure({
    required this.summary,
    required this.child,
    this.open = false,
    this.showChevron = true,
    this.showTreeLines = true,
    this.variant = DisclosureVariant.default_,
    this.onOpenChange,
    this.chevronColor,
    super.key,
  }) : _accordion = false;
  const ArcaneDisclosure._row({
    required this.summary,
    required this.child,
    required this.open,
    required this.onOpenChange,
    required this.chevronColor,
    required this.variant,
    super.key,
  }) : _accordion = true,
       showChevron = true,
       showTreeLines = false;
  const ArcaneDisclosure.minimal({
    required this.summary,
    required this.child,
    this.open = false,
    this.showChevron = true,
    this.showTreeLines = true,
    this.onOpenChange,
    this.chevronColor,
    super.key,
  }) : _accordion = false,
       variant = DisclosureVariant.minimal;
  const ArcaneDisclosure.bordered({
    required this.summary,
    required this.child,
    this.open = false,
    this.showChevron = true,
    this.showTreeLines = true,
    this.onOpenChange,
    this.chevronColor,
    super.key,
  }) : _accordion = false,
       variant = DisclosureVariant.bordered;
  const ArcaneDisclosure.filled({
    required this.summary,
    required this.child,
    this.open = false,
    this.showChevron = true,
    this.showTreeLines = true,
    this.onOpenChange,
    this.chevronColor,
    super.key,
  }) : _accordion = false,
       variant = DisclosureVariant.filled;

  @override
  State<ArcaneDisclosure> createState() => _DisclosureState();
}

class _DisclosureState extends State<ArcaneDisclosure> {
  late bool local = widget.open;
  @override
  void didUpdateWidget(ArcaneDisclosure previous) {
    if (previous.open != widget.open || previous.onOpenChange != null) {
      local = widget.open;
    }
  }

  @override
  Widget build(BuildContext context) {
    final change = widget.onOpenChange;
    final expanded = change == null ? local : widget.open;
    final face = DisclosureFace.resolve(
      context.theme,
      widget._accordion,
      widget.variant,
    );
    final panel = Collection(
      gap: face == null ? 8 : 0,
      children: [
        DisclosureTrigger(
          face: face,
          summary:
              face?.typography(widget.summary, summary: true) ?? widget.summary,
          expanded: expanded,
          variant: widget.variant,
          showChevron: widget.showChevron,
          chevronColor: widget.chevronColor,
          onPressed: () {
            if (change == null) {
              setState(() => local = !local);
            } else {
              change(!expanded);
            }
          },
        ),
        if (expanded)
          face?.content(widget.child, widget.showTreeLines) ??
              DisclosureContent(
                child: widget.child,
                showTreeLines: widget.showTreeLines,
              ),
      ],
    );
    return face == null || widget._accordion ? panel : face.frame(panel);
  }
}

class ArcaneDisclosureItem {
  final Widget summary, content;
  final bool showChevron;
  const ArcaneDisclosureItem({
    required this.summary,
    required this.content,
    this.showChevron = true,
  });
}

class ArcaneDisclosureGroup extends StatelessWidget {
  final List<ArcaneDisclosureItem> items;
  final double gap;
  final DisclosureVariant variant;
  final int? initialOpenIndex;
  const ArcaneDisclosureGroup({
    required this.items,
    this.gap = 8,
    this.variant = DisclosureVariant.default_,
    this.initialOpenIndex,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Collection(
    gap: gap,
    children: [
      for (final (i, item) in items.indexed)
        ArcaneDisclosure(
          key: item.summary.key,
          summary: item.summary,
          child: item.content,
          variant: variant,
          open: initialOpenIndex == i,
          showChevron: item.showChevron,
          showTreeLines: false,
        ),
    ],
  );
}

enum AccordionVariant { standard, faq }

class ArcaneAccordionItem {
  final String title, content;
  final String? id, category;
  final Widget? customContent, customTitle;
  final bool defaultOpen;
  final Color? accentColor;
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

class ArcaneAccordion extends StatefulWidget {
  final List<ArcaneAccordionItem> items;
  final bool allowMultiple, bordered;
  final AccordionVariant variant;
  final Color? defaultAccentColor;
  final Set<int>? openItems;
  final void Function(int index, bool open)? onToggle;

  const ArcaneAccordion({
    required this.items,
    this.allowMultiple = false,
    this.bordered = false,
    this.variant = AccordionVariant.standard,
    this.defaultAccentColor,
    super.key,
  }) : openItems = null,
       onToggle = null;

  const ArcaneAccordion.faq({
    required this.items,
    this.allowMultiple = true,
    this.bordered = false,
    this.defaultAccentColor,
    super.key,
  }) : variant = AccordionVariant.faq,
       openItems = null,
       onToggle = null;

  /// With [onToggle] the parent owns [openItems] and decides whether to
  /// accept a request or close siblings. Without a callback, seed local
  /// expansion from the indices and reset it when the supplied set changes.
  const ArcaneAccordion.indexed({
    required this.items,
    required Set<int> this.openItems,
    this.onToggle,
    this.allowMultiple = false,
    this.bordered = false,
    this.variant = AccordionVariant.standard,
    this.defaultAccentColor,
    super.key,
  });

  @override
  State<ArcaneAccordion> createState() => _AccordionState();
}

class _AccordionState extends State<ArcaneAccordion> {
  final _open = <Key>{};
  Set<int>? _indices;

  // Renderer inputs have no stable ID and may repeat a title. Use index
  // identity for those rows. Ordinary accordion items still follow their ID.
  Key _key(int index, ArcaneAccordionItem item) =>
      widget.openItems != null && item.id == null
      ? ValueKey(index)
      : ValueKey(item.openKey);

  @override
  void initState() => _sync(null);

  @override
  void didUpdateWidget(ArcaneAccordion oldWidget) => _sync(oldWidget);

  void _sync(ArcaneAccordion? previous) {
    final indices = widget.openItems;
    final old = _indices;
    final controlled = widget.onToggle != null;
    final reset =
        controlled ||
        previous?.onToggle != null ||
        (indices == null) != (old == null) ||
        (indices != null &&
            old != null &&
            (old.length != indices.length || !old.containsAll(indices)));
    if (reset) _open.clear();
    _indices = indices?.toSet();
    final existing = {
      if (!reset && previous != null)
        for (final (i, item) in previous.items.indexed)
          if (indices != null || item.defaultOpen) _key(i, item),
    };
    final keys = <Key>{};
    for (final (i, item) in widget.items.indexed) {
      final key = _key(i, item);
      if (!keys.add(key)) {
        throw ArgumentError(
          'Give accordion items with identical titles distinct IDs.',
        );
      }
      final initiallyOpen = indices?.contains(i) ?? item.defaultOpen;
      if (initiallyOpen && !existing.contains(key)) {
        _open.add(key);
      }
    }
    _open.retainAll(keys);
    if (indices == null && !widget.allowMultiple && _open.length > 1) {
      _open.retainAll([_open.last]);
    }
  }

  void _change(int index, Key key, bool open) {
    if (!mounted ||
        index >= widget.items.length ||
        _key(index, widget.items[index]) != key ||
        _open.contains(key) == open) {
      return;
    }
    final request = widget.onToggle;
    if (request != null) {
      request(index, open);
      return;
    }
    setState(() {
      if (!open) {
        _open.remove(key);
      } else {
        if (!widget.allowMultiple) _open.clear();
        _open.add(key);
      }
    });
  }

  ArcaneDisclosure _row(int i, ArcaneAccordionItem item) {
    final key = _key(i, item);
    final accent = item.accentColor ?? widget.defaultAccentColor;
    final title = item.customTitle ?? Text(item.title);
    final category = item.category;
    return ArcaneDisclosure._row(
      key: key,
      open: _open.contains(key),
      onOpenChange: (value) => _change(i, key, value),
      variant: widget.bordered
          ? DisclosureVariant.bordered
          : DisclosureVariant.default_,
      chevronColor: accent,
      summary: widget.variant == AccordionVariant.faq && category != null
          ? Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (accent == null)
                  Badge(label: category)
                else
                  ArcaneStatusBadge(
                    label: category,
                    showDot: false,
                    accentColor: accent,
                  ),
                title,
              ],
            )
          : title,
      child: item.customContent ?? Text(item.content),
    );
  }

  @override
  Widget build(BuildContext context) {
    final face = DisclosureFace.resolve(
      context.theme,
      true,
      widget.bordered ? DisclosureVariant.bordered : DisclosureVariant.default_,
    );
    final rows = Collection(
      gap: face?.gap ?? 8,
      children: [
        for (final (i, item) in widget.items.indexed) ...[
          if (i > 0 && face != null && (face.bold || face.simple)) face.divider,
          _row(i, item),
        ],
      ],
    );
    return face?.frame(rows) ?? rows;
  }
}

class ArcaneFaqAccordion extends StatelessWidget {
  final List<({String question, String answer})> faqs;
  const ArcaneFaqAccordion({required this.faqs, super.key});
  @override
  Widget build(BuildContext context) {
    // Unique questions keep their state when the answer is edited. For
    // repeated questions, follow the answer through reordering and distinguish
    // even identical rows by their occurrence within that pair.
    final questions = <String>{};
    final repeated = <String>{
      for (final faq in faqs)
        if (!questions.add(faq.question)) faq.question,
    };
    final occurrences = <({String question, String answer}), int>{};
    return ArcaneAccordion.faq(
      items: [
        for (final faq in faqs)
          ArcaneAccordionItem(
            id: jsonEncode([
              faq.question,
              if (repeated.contains(faq.question)) ...[
                faq.answer,
                occurrences.update(
                  faq,
                  (count) => count + 1,
                  ifAbsent: () => 0,
                ),
              ],
            ]),
            title: faq.question,
            content: faq.answer,
          ),
      ],
    );
  }
}
