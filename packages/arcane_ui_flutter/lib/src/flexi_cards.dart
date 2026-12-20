import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';

// The tile owns the main action's hover edge. Header and footer controls
// retain their own feedback, including when they are also ghost cards.
class FlexiTile extends InheritedWidget {
  const FlexiTile(this.content, {required super.child, super.key});

  final a.Widget content;

  static bool owns(BuildContext context, a.Card card) {
    final content = context
        .dependOnInheritedWidgetOfExactType<FlexiTile>()
        ?.content;
    return content is a.Collection && content.children.contains(card);
  }

  @override
  bool updateShouldNotify(FlexiTile oldWidget) => content != oldWidget.content;
}

Widget nativeFlexiCards(
  BuildContext context,
  a.FlexiCardRun run,
  a.ArcaneTheme theme,
  Widget Function(a.Widget) render,
  bool disabled,
) {
  final group = run.group;
  final reduced =
      theme.reducedMotion || MediaQuery.disableAnimationsOf(context);
  final duration = Duration(
    milliseconds: reduced ? 0 : group.transitionDuration,
  );
  return LayoutBuilder(
    builder: (context, bounds) {
      final width = bounds.hasBoundedWidth
          ? bounds.maxWidth
          : MediaQuery.sizeOf(context).width;
      final widths = group.widths(width, run.active);
      Widget tile(int i) {
        final selected = i == run.active;
        final color = selected ? theme.colors.focusRing : theme.borderColor;
        final stroke = theme.borderWidth.clamp(1.0, double.infinity);
        final parts = run.content(i);
        final content = FlexiTile(parts, child: render(parts));
        final before = group.heightPreLock;
        final after = group.heightPostLock ?? before;
        final body = after == null
            ? content
            : TweenAnimationBuilder<double>(
                duration: duration,
                curve: Curves.fastOutSlowIn,
                tween: Tween(end: selected ? 1 : 0),
                child: SingleChildScrollView(primary: false, child: content),
                builder: (_, progress, viewport) => _CardHeight(
                  before: before == null
                      ? null
                      : (before - 2 * stroke).clamp(0.0, double.infinity),
                  after: (after - 2 * stroke).clamp(0.0, double.infinity),
                  progress: progress,
                  child: viewport!,
                ),
              );
        final surface = AnimatedContainer(
          duration: duration,
          curve: Curves.fastOutSlowIn,
          width: widths[i],
          transformAlignment: Alignment.center,
          transform: Matrix4.diagonal3Values(
            1,
            selected && group.scaleHeight && !reduced
                ? group.heightScaleFactor
                : 1,
            1,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(theme.radius),
            color: Color(theme.colors.surface),
            border: Border.all(color: Color(color), width: stroke),
          ),
          child: body,
        );
        return MouseRegion(
          key: group.items[i].key == null ? null : ValueKey(group.items[i].key),
          onEnter: disabled ? null : (_) => run.hover(i, true),
          onExit: disabled ? null : (_) => run.hover(i, false),
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: disabled ? null : (focus) => run.focus(i, focus),
            onKeyEvent: (_, event) {
              if (disabled ||
                  event is! KeyDownEvent ||
                  event.logicalKey != LogicalKeyboardKey.escape ||
                  run.active == null) {
                return KeyEventResult.ignored;
              }
              run.dismiss();
              return KeyEventResult.handled;
            },
            child: surface,
          ),
        );
      }

      return Wrap(
        spacing: group.gap,
        runSpacing: group.gap,
        children: [for (var i = 0; i < widths.length; i++) tile(i)],
      );
    },
  );
}

// Width may be animating at the same time. Measure the natural height at the
// current width instead of interpolating a BoxConstraints with infinite height.
class _CardHeight extends SingleChildRenderObjectWidget {
  final double? before;
  final double after, progress;
  const _CardHeight({
    required this.before,
    required this.after,
    required this.progress,
    required super.child,
  });
  @override
  _RenderCardHeight createRenderObject(BuildContext context) =>
      _RenderCardHeight((before, after, progress));
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCardHeight renderObject,
  ) {
    renderObject.dimensions = (before, after, progress);
  }
}

class _RenderCardHeight extends RenderProxyBox {
  (double?, double, double) _dimensions;
  _RenderCardHeight(this._dimensions);

  set dimensions((double?, double, double) value) {
    if (_dimensions == value) return;
    _dimensions = value;
    markNeedsLayout();
  }

  Size _measure(BoxConstraints bounds, Size Function(BoxConstraints) measure) {
    final (before, after, progress) = _dimensions;
    if (progress == 1) return measure(bounds.tighten(height: after));
    final natural = before == null ? measure(bounds) : null;
    if (natural != null && progress == 0) return natural;
    final from = before ?? natural!.height;
    return measure(bounds.tighten(height: from + (after - from) * progress));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _measure(constraints, child!.getDryLayout);

  @override
  void performLayout() {
    final viewport = child!;
    size = _measure(constraints, (bounds) {
      viewport.layout(bounds, parentUsesSize: true);
      return viewport.size;
    });
  }
}
