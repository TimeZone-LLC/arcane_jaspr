import 'dart:ui' show SemanticsRole;

import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Curve motionCurve(a.Easing easing) => switch (easing) {
  a.Easing.linear => Curves.linear,
  a.Easing.bounce => const Cubic(0.68, -0.55, 0.265, 1.55),
  a.Easing.ease => Curves.ease,
  a.Easing.easeIn => Curves.easeIn,
  a.Easing.easeOut => Curves.easeOut,
  a.Easing.easeInOut => Curves.easeInOut,
};

class NativePanel extends StatefulWidget {
  final a.Panel panel;
  final Widget child;
  final a.MotionTiming timing;
  const NativePanel(this.panel, this.child, this.timing, {super.key});
  @override
  State<NativePanel> createState() => _PanelState();
}

class _PanelState extends State<NativePanel> {
  OverlayEntry? entry;
  late CapturedThemes themes;
  late TextDirection direction;
  bool scheduled = false;
  final scope = FocusScopeNode(debugLabel: 'Arcane panel');
  FocusNode? trigger;

  void show() {
    trigger = FocusManager.instance.primaryFocus;
    // A modal barrier hides the page's semantics. A portal tied to that
    // page would lose its traversal parent, hiding the dialog as well.
    final overlay = Overlay.of(context);
    entry = OverlayEntry(
      builder: (context) {
        if (!mounted || !widget.panel.isOpen) return const SizedBox.shrink();
        return themes.wrap(
          Directionality(
            textDirection: direction,
            child: Builder(builder: buildOverlay),
          ),
        );
      },
    );
    overlay.insert(entry!);
    // The entry mounts the controls on the next frame. Autofocus alone
    // leaves focus on a trigger that already owns the enclosing route.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.panel.isOpen || scope.context == null) return;
      // Selectable titles and descriptions can take focus. Start with the
      // first control while keeping the surrounding text available to copy.
      final controls = scope.traversalDescendants.where(
        (node) =>
            node.context?.findAncestorWidgetOfExactType<SelectionArea>() ==
            null,
      );
      (controls.firstOrNull ?? scope).requestFocus();
    });
  }

  void releaseFocus() {
    final previous = trigger;
    trigger = null;
    if (!scope.hasFocus) return;
    if (!widget.panel.restoreFocus) {
      // Clear the parent history before Flutter detaches the focused child.
      scope.unfocus();
    } else if (previous != null &&
        previous.context?.mounted == true &&
        previous.canRequestFocus) {
      previous.requestFocus();
    }
  }

  @override
  void deactivate() {
    releaseFocus();
    super.deactivate();
  }

  void remove() {
    entry?.remove();
    entry?.dispose();
    entry = null;
  }

  @override
  void dispose() {
    remove();
    scope.dispose();
    super.dispose();
  }

  void scheduleUpdate() {
    if (scheduled) return;
    scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scheduled = false;
      if (!mounted) return;
      if (!widget.panel.isOpen) {
        releaseFocus();
        remove();
      } else if (entry == null) {
        show();
      } else {
        entry!.markNeedsBuild();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final panel = widget.panel;
    if (panel.isOpen) {
      direction = Directionality.of(context);
      themes = InheritedTheme.capture(
        from: context,
        to: Overlay.of(context).context,
      );
    }
    if (panel.isOpen || entry != null) scheduleUpdate();
    scope.traversalEdgeBehavior = panel.focusTrap
        ? TraversalEdgeBehavior.closedLoop
        : TraversalEdgeBehavior.parentScope;
    return PopScope(
      canPop: !panel.isOpen,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && panel.isOpen) panel.onClose?.call();
      },
      child: const SizedBox.shrink(),
    );
  }

  Widget buildOverlay(BuildContext context) {
    final panel = widget.panel;
    final timing = MediaQuery.disableAnimationsOf(context)
        ? a.MotionTiming.none
        : widget.timing;
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: timing.duration == Duration.zero ? 1.0 : 0.0,
        end: 1.0,
      ),
      duration: timing.duration,
      curve: motionCurve(timing.easing),
      builder: (context, progress, child) {
        final amount = timing.duration == Duration.zero ? 1.0 : progress;
        return Opacity(
          // Overshooting curves may stretch the panel past its final scale.
          opacity: amount.clamp(0.0, 1.0),
          alwaysIncludeSemantics: true,
          child: Stack(
            children: [
              if (panel.focusTrap)
                ModalBarrier(
                  color: panel.showBackdrop
                      ? Colors.black54
                      : Colors.transparent,
                  dismissible: panel.barrierDismissible,
                  onDismiss: () => panel.onClose?.call(),
                  semanticsLabel: 'Close',
                ),
              SafeArea(
                minimum: WindowInsets.of(context).obscured,
                child: Align(
                  alignment: switch (panel.placement) {
                    a.PanelPlacement.start => AlignmentDirectional.centerStart,
                    a.PanelPlacement.end => AlignmentDirectional.centerEnd,
                    a.PanelPlacement.left => Alignment.centerLeft,
                    a.PanelPlacement.right => Alignment.centerRight,
                    a.PanelPlacement.top => Alignment.topCenter,
                    a.PanelPlacement.bottom => Alignment.bottomCenter,
                    _ => Alignment.center,
                  },
                  child: Padding(
                    padding: panel.placement == a.PanelPlacement.center
                        ? const EdgeInsets.all(12)
                        : EdgeInsets.zero,
                    child: LayoutBuilder(
                      builder: (context, bounds) {
                        final size = MediaQuery.sizeOf(context);
                        final viewport = (
                          width: size.width,
                          height: size.height,
                        );
                        final rem = MediaQuery.textScalerOf(context).scale(16);
                        final width =
                            panel.width?.resolve(
                              bounds.maxWidth,
                              viewport: viewport,
                              rem: rem,
                            ) ??
                            bounds.maxWidth;
                        return SizedBox(
                          width: width.clamp(0.0, panel.maxWidth).toDouble(),
                          height: panel.height?.resolve(
                            bounds.maxHeight,
                            viewport: viewport,
                            rem: rem,
                          ),
                          child: Transform.scale(
                            scale: .96 + .04 * amount,
                            child: child,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      child: surface(context, panel),
    );
  }

  Widget surface(BuildContext context, a.Panel panel) => TapRegion(
    onTapOutside: !panel.focusTrap && panel.barrierDismissible
        ? (_) => panel.onClose?.call()
        : null,
    child: Semantics(
      identifier: panel.id,
      role: panel.alert ? SemanticsRole.alertDialog : SemanticsRole.dialog,
      scopesRoute: panel.focusTrap,
      namesRoute: panel.focusTrap,
      explicitChildNodes: true,
      label: panel.label,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (panel.escapeCloses) panel.onClose?.call();
          },
        },
        child: FocusScope(
          node: scope,
          child: Material(
            borderRadius: BorderRadius.circular(12),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (panel.showDragHandle)
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.outline,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  widget.child,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
