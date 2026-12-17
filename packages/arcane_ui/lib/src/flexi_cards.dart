import 'dart:math' as math;

import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';

/// The header and footer sit outside the main action and can have their own
/// controls. As in the original renderer, a destination takes priority over a tap.
class FlexiCardItem {
  final ArcaneGlyph icon;
  final String shortText, longText;
  final Widget? header, footer;
  final VoidCallback? onTap;
  final String? href;
  final ValueChanged<Uri>? onNavigate;
  final Key? key;

  const FlexiCardItem({
    required this.icon,
    required this.shortText,
    required this.longText,
    this.header,
    this.footer,
    this.onTap,
    this.href,
    this.onNavigate,
    this.key,
  });
}

/// Cards share each run's spare space according to their flex weights.
/// Locks are logical pixels. Narrow parents always take precedence.
class ArcaneFlexiCards extends StatefulWidget {
  final List<FlexiCardItem> items;
  final double collapsedFlex,
      expandedFlex,
      heightScaleFactor,
      gap,
      minCardWidth;
  final bool scaleHeight;
  final int transitionDuration;
  final double? heightPreLock, heightPostLock, widthPreLock, widthPostLock;

  const ArcaneFlexiCards({
    required this.items,
    this.collapsedFlex = 1,
    this.expandedFlex = 2,
    this.scaleHeight = false,
    this.heightScaleFactor = 1.05,
    this.gap = 24,
    this.minCardWidth = 200,
    this.transitionDuration = 300,
    this.heightPreLock,
    this.heightPostLock,
    this.widthPreLock,
    this.widthPostLock,
    super.key,
  }) : assert(collapsedFlex > 0 && collapsedFlex < double.infinity),
       assert(expandedFlex > 0 && expandedFlex < double.infinity),
       assert(heightScaleFactor > 0 && heightScaleFactor < double.infinity),
       assert(gap >= 0 && gap < double.infinity),
       assert(minCardWidth > 0 && minCardWidth < double.infinity),
       assert(transitionDuration >= 0),
       assert(
         heightPreLock == null ||
             (heightPreLock > 0 && heightPreLock < double.infinity),
       ),
       assert(
         heightPostLock == null ||
             (heightPostLock > 0 && heightPostLock < double.infinity),
       ),
       assert(
         widthPreLock == null ||
             (widthPreLock > 0 && widthPreLock < double.infinity),
       ),
       assert(
         widthPostLock == null ||
             (widthPostLock > 0 && widthPostLock < double.infinity),
       );

  @override
  State<ArcaneFlexiCards> createState() => _FlexiState();

  double? widthLock(bool active) =>
      active ? widthPostLock ?? widthPreLock : widthPreLock;
  double? heightLock(bool active) =>
      active ? heightPostLock ?? heightPreLock : heightPreLock;
  double weight(int index, int? active) {
    if (widthLock(index == active) != null) return 0;
    if (this is ArcaneFlexiCardsSimple || active == null) return collapsedFlex;
    return index == active ? expandedFlex : collapsedFlex * .8;
  }

  /// Mirror the browser's wrapping flex layout on hosts without CSS.
  List<double> widths(double available, int? active) {
    final widths = [
      for (var i = 0; i < items.length; i++)
        math.min(
          available,
          math.max(minCardWidth, widthLock(i == active) ?? minCardWidth),
        ),
    ];
    var start = 0;
    while (start < widths.length) {
      var end = start;
      var free = available;
      var total = 0.0;
      while (end < widths.length) {
        final needed = widths[end] + (end == start ? 0 : gap);
        if (end > start && needed > free) break;
        free -= needed;
        total += weight(end, active);
        end++;
      }
      if (total > 0 && free > 0) {
        for (var i = start; i < end; i++) {
          widths[i] += free * (weight(i, active) / total);
        }
      }
      start = end;
    }
    return widths;
  }
}

/// Equal widths even when the user highlights an item.
class ArcaneFlexiCardsSimple extends ArcaneFlexiCards {
  const ArcaneFlexiCardsSimple({required super.items, super.gap, super.key});
}

class _FlexiState extends State<ArcaneFlexiCards> {
  int? _hover, _focus, _pinned;
  bool _dismissed = false;

  @override
  void didUpdateWidget(ArcaneFlexiCards oldWidget) {
    int? remap(int? index) {
      if (index == null || index >= oldWidget.items.length) return null;
      final previous = oldWidget.items[index];
      if (previous.key == null) {
        return index < widget.items.length &&
                widget.items[index].shortText == previous.shortText
            ? index
            : null;
      }
      final next = widget.items.indexWhere((item) => item.key == previous.key);
      return next < 0 ? null : next;
    }

    _hover = remap(_hover);
    _focus = remap(_focus);
    _pinned = remap(_pinned);
  }

  void _track(int index, bool inside, {required bool focus}) {
    if (!mounted || index >= widget.items.length) return;
    final before = focus ? _focus : _hover;
    if (inside ? before == index : before != index) return;
    setState(() {
      if (inside) _dismissed = false;
      if (focus) {
        if (inside) _hover = null;
        _focus = inside ? index : null;
      } else {
        _hover = inside ? index : null;
      }
    });
  }

  void _dismiss() {
    if (!mounted) return;
    setState(() {
      _pinned = null;
      _dismissed = true;
    });
  }

  void _pin(int index) {
    if (!mounted) return;
    if (_pinned == index) return _dismiss();
    setState(() {
      _dismissed = false;
      _pinned = index;
    });
  }

  @override
  Widget build(BuildContext context) => FlexiCardRun(
    widget,
    _dismissed ? null : _hover ?? _focus ?? _pinned,
    _pinned,
    (i, inside) => _track(i, inside, focus: false),
    (i, inside) => _track(i, inside, focus: true),
    _pin,
    _dismiss,
  );
}

/// Host layout and event boundary. Both hosts render the same card content.
class FlexiCardRun extends Widget {
  final ArcaneFlexiCards group;
  final int? active, pinned;
  final void Function(int, bool) hover, focus;
  final void Function(int) pin;
  final VoidCallback dismiss;

  const FlexiCardRun(
    this.group,
    this.active,
    this.pinned,
    this.hover,
    this.focus,
    this.pin,
    this.dismiss, {
    super.key,
  });

  Widget content(int index) {
    final item = group.items[index];
    final passive = item.href == null && item.onTap == null;
    return Collection(
      gap: 0,
      children: [
        if (item.header != null)
          Padding(padding: const EdgeInsets.all(12), child: item.header!),
        Card(
          variant: CardVariant.ghost,
          fillWidth: true,
          labelInContent: true,
          padding: const EdgeInsets.all(20),
          href: item.href,
          onNavigate: item.onNavigate,
          onTap: item.href != null ? null : item.onTap ?? () => pin(index),
          pressed: passive ? pinned == index : null,
          ariaLabel: '${item.shortText} ${item.longText}',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              item.icon.sized(IconSize.xl),
              Text(
                item.shortText,
                weight: FontWeight.w600,
                size: FontSize.lg,
                selectable: false,
              ),
              Text(item.longText, muted: true, selectable: false),
            ],
          ),
        ),
        if (item.footer != null)
          Padding(padding: const EdgeInsets.all(12), child: item.footer!),
      ],
    );
  }
}
