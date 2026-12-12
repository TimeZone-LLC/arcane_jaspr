import 'dart:async';

import 'package:arcane_jaspr/flutter.dart';

import '../../core/decoration/arcane_decoration.dart';
import '../../core/theme_provider.dart';
import '../../util/style_types/arcane_style_data.dart';

export '../../core/props/floating_props.dart'
    show FloatingTrigger, FloatingPosition, FloatingProps;

/// A unified floating content component.
///
/// Replaces the separate Tooltip, Popover, and Hovercard components with
/// a single flexible component that handles all floating content patterns:
///
/// - **Tooltip mode**: Simple text hint on hover
/// - **Popover mode**: Rich content panel on click
/// - **Hovercard mode**: Content shown after the configured hover delays
///
/// Use the named constructors for common patterns or the default constructor
/// for full control.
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

  /// Literal, theme-permeable style override (always applied, wins over theme).
  final ArcaneStyleData? styles;

  /// Semantic, theme-interpreted decoration (elevation + theme-specific fields).
  final ArcaneDecoration? decoration;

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
    this.styles,
    this.decoration,
    super.key,
  });

  /// Creates a simple text tooltip that appears on hover.
  ///
  /// Best for providing hints or descriptions for UI elements.
  const ArcaneHoverCard.tooltip({
    this.id,
    required Widget child,
    required String this.textContent,
    this.position = FloatingPosition.top,
    this.maxWidth = 250,
    this.styles,
    this.decoration,
    super.key,
  }) : trigger = child,
       content = null,
       triggerType = FloatingTrigger.hover,
       isOpen = null,
       onOpenChange = null,
       showArrow = false,
       offset = 8,
       openDelay = 0,
       closeDelay = 0,
       closeOnOutsideClick = true,
       closeOnEscape = true,
       closeOnPress = true;

  /// Creates a tooltip with custom component content.
  const ArcaneHoverCard.tooltipCustom({
    this.id,
    required Widget child,
    required Widget this.content,
    this.position = FloatingPosition.top,
    this.maxWidth,
    this.styles,
    this.decoration,
    super.key,
  }) : trigger = child,
       textContent = null,
       triggerType = FloatingTrigger.hover,
       isOpen = null,
       onOpenChange = null,
       showArrow = false,
       offset = 8,
       openDelay = 0,
       closeDelay = 0,
       closeOnOutsideClick = true,
       closeOnEscape = true,
       closeOnPress = true;

  /// Creates a click-triggered popover with rich content.
  ///
  /// Best for menus, forms, or interactive content that should
  /// persist until dismissed.
  const ArcaneHoverCard.popover({
    this.id,
    required this.trigger,
    required Widget this.content,
    this.position = FloatingPosition.bottom,
    this.isOpen,
    this.onOpenChange,
    this.showArrow = true,
    this.offset = 8,
    this.closeOnOutsideClick = true,
    this.closeOnEscape = true,
    this.styles,
    this.decoration,
    super.key,
  }) : textContent = null,
       triggerType = FloatingTrigger.click,
       closeOnPress = false,
       openDelay = 0,
       closeDelay = 0,
       maxWidth = null;

  /// Creates a hover-triggered card with configurable delays.
  ///
  /// Best for preview cards that show additional info on hover,
  /// like user profile previews or link previews.
  const ArcaneHoverCard.hovercard({
    this.id,
    required this.trigger,
    required Widget this.content,
    this.position = FloatingPosition.top,
    this.showArrow = true,
    this.offset = 8,
    this.openDelay = 200,
    this.closeDelay = 300,
    this.isOpen,
    this.onOpenChange,
    this.styles,
    this.decoration,
    super.key,
  }) : textContent = null,
       triggerType = FloatingTrigger.hover,
       maxWidth = null,
       closeOnOutsideClick = true,
       closeOnEscape = true,
       closeOnPress = false;

  @override
  State<ArcaneHoverCard> createState() => _ArcaneHoverCardState();
}

class _ArcaneHoverCardState extends State<ArcaneHoverCard> {
  bool _internalIsOpen = false;
  bool _hovered = false;
  bool _focused = false;

  /// Pressed since the pointer came in: stays closed until it leaves.
  bool _pressed = false;

  /// The pointer is in the card or its trigger, or left it under
  /// closeDelay ago. A card open without it lets clicks through.
  bool _pointerIn = false;
  Timer? _openTimer;
  Timer? _closeTimer;
  Timer? _releaseTimer;

  bool get _isOpen => widget.isOpen ?? _internalIsOpen;

  @override
  void dispose() {
    _cancelTimers();
    _releaseTimer?.cancel();
    super.dispose();
  }

  void _setPointerIn(bool value) {
    _releaseTimer?.cancel();
    _releaseTimer = null;
    if (_pointerIn == value) return;
    if (_isOpen) {
      setState(() => _pointerIn = value);
    } else {
      _pointerIn = value;
    }
  }

  void _cancelTimers() {
    _openTimer?.cancel();
    _openTimer = null;
    _closeTimer?.cancel();
    _closeTimer = null;
  }

  void _startOpenTimer() {
    _cancelTimers();
    if (widget.openDelay <= 0) {
      _open();
    } else {
      _openTimer = Timer(Duration(milliseconds: widget.openDelay), _open);
    }
  }

  void _startCloseTimer() {
    _cancelTimers();
    if (widget.closeDelay <= 0) {
      _close();
    } else {
      _closeTimer = Timer(Duration(milliseconds: widget.closeDelay), _close);
    }
  }

  void _toggle() {
    _cancelTimers();
    final bool newState = !_isOpen;
    if (widget.isOpen == null) {
      setState(() => _internalIsOpen = newState);
    }
    widget.onOpenChange?.call(newState);
  }

  void _open() {
    if (!_isOpen) {
      if (widget.isOpen == null) {
        setState(() => _internalIsOpen = true);
      }
      widget.onOpenChange?.call(true);
    }
  }

  void _close() {
    if (_isOpen) {
      if (widget.isOpen == null) {
        setState(() => _internalIsOpen = false);
      }
      widget.onOpenChange?.call(false);
    }
  }

  void _handleMouseEnter() {
    _hovered = true;
    _setPointerIn(true);
    if (!_pressed) _startOpenTimer();
  }

  void _handleMouseLeave() {
    _hovered = false;
    _pressed = false;
    // Once the pointer has not come back across the gap, a card that focus
    // keeps open stops taking clicks meant for what it covers.
    _releaseTimer?.cancel();
    _releaseTimer = Timer(
      Duration(milliseconds: widget.closeDelay),
      () => _setPointerIn(false),
    );
    if (!_focused) _startCloseTimer();
  }

  void _handlePress() {
    _pressed = true;
    _focused = false;
    _cancelTimers();
    _close();
  }

  void _handleFocus() {
    _focused = true;
    _cancelTimers();
    _open();
  }

  void _handleBlur() {
    if (!mounted) return;
    _focused = false;
    if (!_hovered) _startCloseTimer();
  }

  void _handleOpenChange(bool open) {
    _cancelTimers();
    if (open) {
      _open();
    } else {
      _close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isTextTooltip =
        widget.textContent != null && widget.content == null;

    return context.renderers.floating(
      FloatingProps(
        id: widget.id,
        trigger: widget.trigger,
        content: widget.content,
        textContent: widget.textContent,
        isOpen: _isOpen,
        triggerType: widget.triggerType,
        position: widget.position,
        onToggle: _toggle,
        onMouseEnter: _handleMouseEnter,
        onMouseLeave: _handleMouseLeave,
        onFocus: _handleFocus,
        onBlur: _handleBlur,
        onPress: widget.closeOnPress ? _handlePress : null,
        onOpenChange: _handleOpenChange,
        passThrough:
            widget.triggerType == FloatingTrigger.hover &&
            _isOpen &&
            !_pointerIn,
        showArrow: widget.showArrow,
        offset: widget.offset,
        maxWidth: widget.maxWidth ?? (isTextTooltip ? 250 : null),
        closeOnOutsideClick: widget.closeOnOutsideClick,
        closeOnEscape: widget.closeOnEscape,
        styles: widget.styles,
        decoration: widget.decoration,
      ),
    );
  }
}
