import 'dart:async';
import 'dart:math' as math;

import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/widgets.dart';

enum FloatingTrigger {
  /// Show on hover (for tooltips and hovercards)
  hover,

  /// Show on click (for popovers)
  click,

  /// Manually controlled via isOpen
  manual,
}

/// Position of floating content relative to trigger.
enum FloatingPosition {
  top,
  bottom,
  left,
  right,
  topStart,
  topEnd,
  bottomStart,
  bottomEnd,
}

class ArcaneHoverCard extends StatefulWidget {
  final String? id;
  final Widget trigger;
  final Widget? content;
  final String? textContent;
  final FloatingTrigger triggerType;
  final FloatingPosition position;
  final bool? isOpen;
  final void Function(bool isOpen)? onOpenChange;
  final bool showArrow;
  final int offset;
  final int openDelay;
  final int closeDelay;
  final double? maxWidth;
  final bool closeOnOutsideClick;
  final bool closeOnEscape;

  /// A pointer press on the trigger closes the surface, and it stays closed
  /// until the pointer leaves (Radix tooltips). On for tooltips.
  final bool closeOnPress;

  final VoidCallback? onToggle,
      onMouseEnter,
      onMouseLeave,
      onFocus,
      onBlur,
      onPress;
  final bool passThrough;
  final bool _renderer;

  bool get isTextTooltip => textContent != null && content == null;

  const ArcaneHoverCard({
    this.id,
    required this.trigger,
    this.content,
    this.textContent,
    this.triggerType = FloatingTrigger.hover,
    this.position = FloatingPosition.top,
    this.isOpen,
    this.onOpenChange,
    this.showArrow = true,
    this.offset = 8,
    this.openDelay = 0,
    this.closeDelay = 0,
    this.maxWidth,
    this.closeOnOutsideClick = true,
    this.closeOnEscape = true,
    this.closeOnPress = false,
    super.key,
  }) : _renderer = false,
       onToggle = null,
       onMouseEnter = null,
       onMouseLeave = null,
       onFocus = null,
       onBlur = null,
       onPress = null,
       passThrough = false;

  /// Low-level floating events. With [isOpen] supplied the owner handles
  /// trigger events and receives dismissal requests through [onOpenChange].
  const ArcaneHoverCard.controlled({
    this.id,
    required this.trigger,
    this.content,
    this.textContent,
    this.isOpen,
    this.triggerType = FloatingTrigger.hover,
    this.position = FloatingPosition.top,
    this.onOpenChange,
    this.onToggle,
    this.onMouseEnter,
    this.onMouseLeave,
    this.onFocus,
    this.onBlur,
    this.onPress,
    this.showArrow = true,
    this.offset = 8,
    this.openDelay = 0,
    this.closeDelay = 0,
    this.maxWidth,
    this.closeOnOutsideClick = true,
    this.closeOnEscape = true,
    this.passThrough = false,
    super.key,
  }) : _renderer = true,
       closeOnPress = false;

  /// Creates a simple text tooltip that appears on hover.
  const ArcaneHoverCard.tooltip({
    String? id,
    required Widget child,
    required String textContent,
    FloatingPosition position = FloatingPosition.top,
    double? maxWidth = 250,
    Key? key,
  }) : this(
         id: id,
         trigger: child,
         textContent: textContent,
         position: position,
         maxWidth: maxWidth,
         showArrow: false,
         closeOnPress: true,
         key: key,
       );

  /// Creates a tooltip with custom component content.
  const ArcaneHoverCard.tooltipCustom({
    String? id,
    required Widget child,
    required Widget content,
    FloatingPosition position = FloatingPosition.top,
    double? maxWidth,
    Key? key,
  }) : this(
         id: id,
         trigger: child,
         content: content,
         position: position,
         maxWidth: maxWidth,
         showArrow: false,
         closeOnPress: true,
         key: key,
       );

  /// Creates a click-triggered popover with rich content.
  const ArcaneHoverCard.popover({
    String? id,
    required Widget trigger,
    required Widget content,
    FloatingPosition position = FloatingPosition.bottom,
    bool? isOpen,
    void Function(bool isOpen)? onOpenChange,
    bool showArrow = true,
    int offset = 8,
    bool closeOnOutsideClick = true,
    bool closeOnEscape = true,
    Key? key,
  }) : this(
         id: id,
         trigger: trigger,
         content: content,
         position: position,
         triggerType: FloatingTrigger.click,
         isOpen: isOpen,
         onOpenChange: onOpenChange,
         showArrow: showArrow,
         offset: offset,
         closeOnOutsideClick: closeOnOutsideClick,
         closeOnEscape: closeOnEscape,
         key: key,
       );

  /// Creates a hover-triggered card with configurable delays.
  const ArcaneHoverCard.hovercard({
    String? id,
    required Widget trigger,
    required Widget content,
    FloatingPosition position = FloatingPosition.top,
    bool showArrow = true,
    int offset = 8,
    int openDelay = 200,
    int closeDelay = 300,
    bool? isOpen,
    void Function(bool isOpen)? onOpenChange,
    Key? key,
  }) : this(
         id: id,
         trigger: trigger,
         content: content,
         position: position,
         showArrow: showArrow,
         offset: offset,
         openDelay: openDelay,
         closeDelay: closeDelay,
         isOpen: isOpen,
         onOpenChange: onOpenChange,
         key: key,
       );

  @override
  State<ArcaneHoverCard> createState() => _ArcaneHoverCardState();
}

class _ArcaneHoverCardState extends State<ArcaneHoverCard> {
  bool _internalIsOpen = false;

  bool _hovered = false, _focused = false, _pressed = false;
  Timer? _timer, _release;
  bool _pointerIn = false;
  bool get parentHandlesEvents => widget._renderer && widget.isOpen != null;
  bool get open => widget.isOpen ?? _internalIsOpen;
  bool get hover => widget.triggerType == FloatingTrigger.hover;

  @override
  void dispose() {
    _timer?.cancel();
    _release?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(ArcaneHoverCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reset =
        oldWidget.triggerType != widget.triggerType ||
        oldWidget._renderer != widget._renderer ||
        oldWidget.id != widget.id ||
        (oldWidget.isOpen == null) != (widget.isOpen == null);
    if (reset || oldWidget.isOpen != widget.isOpen) _timer?.cancel();
    if (reset) {
      _release?.cancel();
      _internalIsOpen = _focused = _hovered = _pressed = _pointerIn = false;
    }
  }

  void pointerIn(bool inside) {
    if (!mounted || _pointerIn == inside) return;
    if (open) {
      setState(() => _pointerIn = inside);
    } else {
      _pointerIn = inside;
    }
  }

  void change(bool value) {
    _timer?.cancel();
    if (!mounted || open == value) return;
    if (widget.isOpen == null) setState(() => _internalIsOpen = value);
    widget.onOpenChange?.call(value);
  }

  void schedule(bool show, int delay) {
    _timer?.cancel();
    if (delay <= 0) {
      change(show);
    } else {
      _timer = Timer(Duration(milliseconds: delay), () => change(show));
    }
  }

  void enter(bool inside) {
    if (!mounted || !hover || _hovered == inside) return;
    _hovered = inside;
    final source = widget;
    (inside ? source.onMouseEnter : source.onMouseLeave)?.call();
    if (!mounted || !identical(widget, source) || parentHandlesEvents) return;
    _release?.cancel();
    if (inside) {
      if (!source._renderer) pointerIn(true);
      if (!_pressed) schedule(true, source.openDelay);
    } else {
      _pressed = false;
      if (!source._renderer) {
        // Keep the card interactive while crossing the anchor gap.
        if (source.closeDelay > 0) {
          _release = Timer(
            Duration(milliseconds: source.closeDelay),
            () => pointerIn(false),
          );
        } else {
          pointerIn(false);
        }
      }
      if (!_focused) schedule(false, source.closeDelay);
    }
  }

  void focus(bool focused) {
    if (!mounted || !hover) return;
    _focused = focused;
    final source = widget;
    (focused ? source.onFocus : source.onBlur)?.call();
    if (!mounted || !identical(widget, source) || parentHandlesEvents) return;
    if (focused && !_pressed) {
      change(true);
    } else if (!_hovered) {
      schedule(false, source.closeDelay);
    }
  }

  void press() {
    if (!mounted || !hover) return;
    if (widget.closeOnPress) {
      dismiss();
    } else {
      widget.onPress?.call();
    }
  }

  void dismiss() {
    if (!mounted) return;
    _pressed = _hovered;
    _focused = false;
    change(false);
  }

  @override
  Widget build(BuildContext context) {
    final source = widget;
    bool current() => mounted && identical(source, widget);
    return FloatingSurface(
      source,
      open: open,
      passThrough: source._renderer
          ? source.passThrough
          : hover && open && !_pointerIn,
      change: (next) {
        if (current() && !parentHandlesEvents) change(next);
      },
      enter: (inside) {
        if (current()) enter(inside);
      },
      focus: (focused) {
        if (current()) focus(focused);
      },
      press: () {
        if (current()) press();
      },
      dismiss: () {
        if (current()) dismiss();
      },
      activate: (action) {
        if (!current()) return;
        action?.call();
        if (!current()) return;
        source.onToggle?.call();
        if (current() && !parentHandlesEvents) change(!open);
      },
    );
  }
}

/// Both adapters use these callbacks and the same collision calculations.
class FloatingSurface extends Widget {
  final ArcaneHoverCard card;
  final bool open;
  final ValueChanged<bool> change, enter, focus;
  final VoidCallback dismiss;
  final VoidCallback? press;
  final bool passThrough;
  final void Function(VoidCallback? action)? activate;
  const FloatingSurface(
    this.card, {
    required this.open,
    required this.change,
    required this.enter,
    required this.focus,
    required this.dismiss,
    this.press,
    this.passThrough = false,
    this.activate,
    super.key,
  });
  bool get hover => card.triggerType == FloatingTrigger.hover;
  bool get tooltip => hover && card.closeOnPress;
  Widget get content =>
      card.content ?? Text(card.textContent ?? '', selectable: false);

  Widget get trigger {
    final source = card.trigger;
    if (card.triggerType != FloatingTrigger.click) return source;
    void toggle([VoidCallback? action]) {
      final handler = activate;
      if (handler != null) {
        handler(action);
      } else {
        action?.call();
        change(!open);
      }
    }

    if (source is IconButton) {
      return Button(
        icon: source.icon,
        semanticLabel:
            source.semanticLabel ?? source.tooltip ?? source.icon.description,
        variant: source.variant,
        size: source.size,
        loading: source.loading,
        disabled: source.disabled,
        onPressed: () => toggle(source.onPressed),
      );
    }
    if (source is! Button) {
      return Button.ghost(child: source, onPressed: toggle);
    }
    return Button(
      id: source.id,
      pressed: source.pressed,
      label: source.label,
      semanticLabel: source.semanticLabel,
      child: source.child,
      variant: source.variant,
      icon: source.icon,
      iconPosition: source.iconPosition,
      size: source.size,
      disabled: source.disabled,
      loading: source.loading,
      fullWidth: source.fullWidth,
      truncate: source.truncate,
      onPressed: () => toggle(source.onPressed),
    );
  }
}

typedef FloatingBounds = ({
  double left,
  double top,
  double width,
  double height,
});

/// Coordinates are local to the usable viewport, after system insets.
({double left, double top}) placeFloating({
  required FloatingBounds anchor,
  required double width,
  required double height,
  required double viewportWidth,
  required double viewportHeight,
  required FloatingPosition position,
  required double offset,
  bool rtl = false,
}) {
  const margin = 8.0;
  final x = anchor.left, y = anchor.top;
  final right = x + anchor.width, bottom = y + anchor.height;
  final start =
      position == FloatingPosition.topStart ||
      position == FloatingPosition.bottomStart;
  final end =
      position == FloatingPosition.topEnd ||
      position == FloatingPosition.bottomEnd;
  var left = start || end
      ? (start != rtl ? x : right - width)
      : x + (anchor.width - width) / 2;
  var top = y + (anchor.height - height) / 2;
  final leftSpace = x - margin - offset,
      rightSpace = viewportWidth - right - margin - offset;
  if ((position == FloatingPosition.left ||
          position == FloatingPosition.right) &&
      math.max(leftSpace, rightSpace) >= width) {
    final preferLeft = position == FloatingPosition.left;
    left = (preferLeft && leftSpace >= width) || rightSpace < width
        ? x - offset - width
        : right + offset;
  } else {
    final preferTop =
        position == FloatingPosition.top ||
        position == FloatingPosition.topStart ||
        position == FloatingPosition.topEnd;
    final above = y - offset - margin,
        below = viewportHeight - bottom - offset - margin;
    final useTop = preferTop
        ? above >= height || above > below
        : below < height && above > below;
    top = useTop ? y - height - offset : bottom + offset;
  }
  return (
    left: left.clamp(margin, math.max(margin, viewportWidth - width - margin)),
    top: top.clamp(margin, math.max(margin, viewportHeight - height - margin)),
  );
}

class ArcaneTooltip extends StatelessWidget {
  final Widget child;
  final String? text;
  final Widget? content;
  final FloatingPosition position;
  final double? maxWidth;

  const ArcaneTooltip({
    required this.child,
    required this.text,
    this.position = FloatingPosition.top,
    this.maxWidth = 250,
    super.key,
  }) : content = null;

  const ArcaneTooltip.custom({
    required this.child,
    required this.content,
    this.position = FloatingPosition.top,
    this.maxWidth,
    super.key,
  }) : text = null;

  @override
  Widget build(BuildContext context) {
    final Widget? currentContent = content;
    if (currentContent != null) {
      return ArcaneHoverCard.tooltipCustom(
        child: child,
        content: currentContent,
        position: position,
        maxWidth: maxWidth,
      );
    }

    return ArcaneHoverCard.tooltip(
      child: child,
      textContent: text ?? '',
      position: position,
      maxWidth: maxWidth ?? 250,
    );
  }
}

class ArcanePopover extends StatelessWidget {
  final String? id;
  final Widget trigger;
  final Widget content;
  final FloatingPosition position;
  final bool? isOpen;
  final void Function(bool isOpen)? onOpenChange;
  final bool showArrow;
  final int offset;
  final bool closeOnOutsideClick;
  final bool closeOnEscape;

  const ArcanePopover({
    this.id,
    required this.trigger,
    required this.content,
    this.position = FloatingPosition.bottom,
    this.isOpen,
    this.onOpenChange,
    this.showArrow = true,
    this.offset = 8,
    this.closeOnOutsideClick = true,
    this.closeOnEscape = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ArcaneHoverCard.popover(
      id: id,
      trigger: trigger,
      content: content,
      position: position,
      isOpen: isOpen,
      onOpenChange: onOpenChange,
      showArrow: showArrow,
      offset: offset,
      closeOnOutsideClick: closeOnOutsideClick,
      closeOnEscape: closeOnEscape,
    );
  }
}
