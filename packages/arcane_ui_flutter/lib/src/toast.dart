import 'package:arcane_ui_flutter/src/panel_hits.dart';
import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NativeToast extends StatefulWidget {
  final a.ToastSurface model;
  final Widget content;
  final bool reducedMotion;
  const NativeToast(
    this.model,
    this.content, {
    this.reducedMotion = false,
    super.key,
  });
  @override
  State<NativeToast> createState() => _NativeToastState();
}

class _NativeToastState extends State<NativeToast> {
  final portal = OverlayPortalController();
  final focus = FocusNode(skipTraversal: true, debugLabel: 'Notification');

  @override
  void initState() {
    super.initState();
    if (!widget.model.stacked) portal.show();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.model.onPresent();
    });
  }

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final dismiss = model.content.dismiss;
    final body = IgnorePointer(
      ignoring: model.isExiting,
      child: ExcludeFocus(
        excluding: model.isExiting,
        child: AnimatedOpacity(
          opacity: model.isExiting ? 0 : 1,
          duration:
              widget.reducedMotion || MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          child: PanelHits(
            controlsOnly: model.passThrough,
            child: MouseRegion(
              onEnter: (_) => model.onHover(true),
              onExit: (_) => model.onHover(false),
              child: Focus(
                focusNode: focus,
                onFocusChange: model.onFocus,
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape): ?dismiss,
                  },
                  child: Material(
                    type: MaterialType.transparency,
                    child: widget.content,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (model.stacked) return body;
    return OverlayPortal(
      controller: portal,
      overlayChildBuilder: (context) => SafeArea(
        minimum: WindowInsets.of(context).obscured,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Align(
            alignment: _alignment(model.position),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: SingleChildScrollView(
                primary: false,
                hitTestBehavior: HitTestBehavior.deferToChild,
                child: body,
              ),
            ),
          ),
        ),
      ),
      child: const SizedBox.shrink(),
    );
  }
}

Alignment _alignment(a.ToastPosition position) => switch (position) {
  a.ToastPosition.topLeft => Alignment.topLeft,
  a.ToastPosition.topCenter => Alignment.topCenter,
  a.ToastPosition.topRight => Alignment.topRight,
  a.ToastPosition.bottomLeft => Alignment.bottomLeft,
  a.ToastPosition.bottomCenter => Alignment.bottomCenter,
  a.ToastPosition.bottomRight => Alignment.bottomRight,
};

class NativeToastStack extends StatefulWidget {
  final a.ToastStack stack;
  final Widget Function(a.Widget) render;
  const NativeToastStack(this.stack, this.render, {super.key});

  @override
  State<NativeToastStack> createState() => _NativeToastStackState();
}

class _NativeToastStackState extends State<NativeToastStack> {
  final portal = OverlayPortalController();
  @override
  void initState() {
    super.initState();
    portal.show();
  }

  @override
  Widget build(BuildContext context) {
    final stack = widget.stack;
    final top = stack.edge(true);
    final bottom = stack.edge(false);
    return OverlayPortal(
      controller: portal,
      overlayChildBuilder: (context) => SafeArea(
        minimum: WindowInsets.of(context).obscured,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: stack.offset,
            vertical: stack.edgeOffset,
          ),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final split = top.isNotEmpty && bottom.isNotEmpty;
              final maxHeight = split
                  ? (bounds.maxHeight - stack.gap).clamp(
                          0.0,
                          bounds.maxHeight,
                        ) /
                        2
                  : bounds.maxHeight;
              Widget region(bool above, List<a.ArcaneToast> entries) {
                return Align(
                  key: ValueKey(above),
                  alignment: above
                      ? Alignment.topCenter
                      : Alignment.bottomCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: maxHeight),
                    child: SingleChildScrollView(
                      primary: false,
                      hitTestBehavior: HitTestBehavior.deferToChild,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: stack.gap,
                        children: [
                          for (final entry in entries)
                            Align(
                              key: ValueKey(entry.key),
                              alignment: _alignment(entry.position),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 380,
                                ),
                                child: widget.render(entry),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return Stack(
                children: [
                  if (top.isNotEmpty) region(true, top),
                  if (bottom.isNotEmpty) region(false, bottom),
                ],
              );
            },
          ),
        ),
      ),
      child: const SizedBox.shrink(),
    );
  }
}
