import 'dart:math' as math;

import 'package:arcane_ui_flutter/src/panel_hits.dart';
import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NativeFloating extends StatefulWidget {
  final a.FloatingSurface surface;
  final Widget Function(a.Widget) render;
  final Widget Function(a.Button, FocusNode) button;
  final a.ArcaneTheme theme;
  final bool disabled;
  const NativeFloating(
    this.surface,
    this.render,
    this.button,
    this.theme,
    this.disabled, {
    super.key,
  });
  @override
  State<NativeFloating> createState() => _FloatingState();
}

class _FloatingState extends State<NativeFloating> {
  final portal = OverlayPortalController();
  final trigger = FocusNode();
  final panel = FocusScopeNode();
  bool pointerFocus = false;
  void pointerDown(PointerDownEvent event) {
    pointerFocus = true;
    final press = surface.press;
    if (press != null) {
      press();
    } else if (card.closeOnPress) {
      surface.dismiss();
    }
  }

  void pointerEnd(PointerEvent event) {
    WidgetsBinding.instance.addPostFrameCallback((_) => pointerFocus = false);
    WidgetsBinding.instance.scheduleFrame();
  }

  a.FloatingSurface get surface => widget.surface;
  a.ArcaneHoverCard get card => surface.card;
  bool get visible => surface.open && !widget.disabled;
  @override
  void initState() {
    super.initState();
    if (visible) portal.show();
  }

  @override
  void didUpdateWidget(NativeFloating previous) {
    super.didUpdateWidget(previous);
    if (visible == (previous.surface.open && !previous.disabled)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!visible) {
        portal.hide();
        return;
      }
      portal.show();
      if (card.triggerType == a.FloatingTrigger.click) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !visible || panel.context == null) return;
          final controls = panel.traversalDescendants.where(
            (node) =>
                node.context?.findAncestorWidgetOfExactType<SelectionArea>() ==
                null,
          );
          (controls.firstOrNull ?? panel).requestFocus();
        });
      }
    });
  }

  @override
  void dispose() {
    trigger.dispose();
    panel.dispose();
    super.dispose();
  }

  void escape() {
    surface.dismiss();
    if (!surface.hover && trigger.canRequestFocus) trigger.requestFocus();
  }

  Widget region(Widget child, {bool popup = false}) {
    return TapRegion(
      groupId: this,
      onTapOutside: !popup && visible && card.closeOnOutsideClick
          ? (_) => surface.dismiss()
          : null,
      child: MouseRegion(
        onEnter: widget.disabled ? null : (_) => surface.enter(true),
        onExit: widget.disabled ? null : (_) => surface.enter(false),
        child: CallbackShortcuts(
          bindings: {
            if (visible && card.closeOnEscape)
              const SingleActivator(LogicalKeyboardKey.escape): escape,
          },
          child: Listener(
            onPointerDown: surface.hover && !widget.disabled
                ? pointerDown
                : null,
            onPointerUp: surface.hover ? pointerEnd : null,
            onPointerCancel: surface.hover ? pointerEnd : null,
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = surface.trigger;
    final child = source is a.Button
        ? widget.button(source, trigger)
        : Focus(
            focusNode: trigger,
            canRequestFocus: source is! a.IconButton && !widget.disabled,
            child: widget.render(source),
          );
    final colors = widget.theme.colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return PopScope(
      canPop: !visible || !card.closeOnEscape,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && visible && card.closeOnEscape) escape();
      },
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) {
          if (!widget.disabled && (!focused || !pointerFocus)) {
            surface.focus(focused);
          }
        },
        child: OverlayPortal.overlayChildLayoutBuilder(
          controller: portal,
          overlayChildBuilder: (context, info) {
            if (!visible) return const SizedBox.shrink();
            final anchor = MatrixUtils.transformRect(
              info.childPaintTransform,
              Offset.zero & info.childSize,
            );
            return CustomSingleChildLayout(
              delegate: _Placement(
                anchor,
                card,
                rtl,
                WindowInsets.of(context).obscured,
              ),
              child: IgnorePointer(
                ignoring: surface.tooltip,
                child: PanelHits(
                  controlsOnly: surface.passThrough,
                  child: region(
                    FocusScope(
                      node: panel,
                      canRequestFocus: !surface.tooltip,
                      child: Material(
                        color: Color(colors.surface),
                        elevation: 5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            widget.theme.radius,
                          ),
                          side: BorderSide(color: Color(colors.muted)),
                        ),
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(surface.tooltip ? 8 : 12),
                          child: widget.render(surface.content),
                        ),
                      ),
                    ),
                    popup: true,
                  ),
                ),
              ),
            );
          },
          child: region(
            Semantics(
              tooltip: surface.tooltip ? card.textContent : null,
              expanded: surface.hover ? null : visible,
              child: GestureDetector(
                onLongPress: surface.hover && !widget.disabled
                    ? () => surface.change(true)
                    : null,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Probe the panel locally before adding anything to the real hit path.
class _Placement extends SingleChildLayoutDelegate {
  final Rect anchor;
  final a.ArcaneHoverCard card;
  final bool rtl;
  final EdgeInsets insets;
  _Placement(this.anchor, this.card, this.rtl, this.insets);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.max(
          0,
          math.min(
            card.maxWidth ?? (card.isTextTooltip ? 250 : 360),
            constraints.maxWidth - insets.horizontal - 16,
          ),
        ),
        maxHeight: math.max(0, constraints.maxHeight - insets.vertical - 16),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final position = a.placeFloating(
      anchor: (
        left: anchor.left - insets.left,
        top: anchor.top - insets.top,
        width: anchor.width,
        height: anchor.height,
      ),
      width: childSize.width,
      height: childSize.height,
      viewportWidth: size.width - insets.horizontal,
      viewportHeight: size.height - insets.vertical,
      position: card.position,
      offset: card.offset.toDouble(),
      rtl: rtl,
    );
    return Offset(position.left + insets.left, position.top + insets.top);
  }

  @override
  bool shouldRelayout(_Placement old) =>
      anchor != old.anchor ||
      card != old.card ||
      rtl != old.rtl ||
      insets != old.insets;
}
