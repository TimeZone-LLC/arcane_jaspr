import 'dart:math' as math;
import 'dart:ui' show ImageFilter, SemanticsRole;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui_flutter/src/button_face.dart' show Win95Bevel;
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:arcane_ui_flutter/src/menu.dart';
import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The shared controls own selection, filtering and open state. Anchor their
/// panel to the field only, leaving errors and clear actions in normal flow.
class NativePicker extends StatefulWidget {
  final a.PickerFace face;
  final a.ArcaneDialog panel;
  final a.Widget? footer;
  final Widget Function(a.Widget) render;
  final Widget Function(FocusNode) button;
  final FocusNode? fieldFocus;
  final ValueChanged<FocusScopeNode> focusCalendar;
  final bool disabled;

  const NativePicker({
    required this.face,
    required this.panel,
    required this.footer,
    required this.render,
    required this.button,
    required this.fieldFocus,
    required this.focusCalendar,
    required this.disabled,
    super.key,
  });

  bool get open => panel.isOpen && !disabled;

  @override
  State<NativePicker> createState() => _NativePickerState();
}

class _NativePickerState extends State<NativePicker> {
  final portal = OverlayPortalController();
  final trigger = FocusNode();
  final scope = FocusScopeNode();
  FocusNode get focus => widget.fieldFocus ?? trigger;
  bool outside = false;

  @override
  void initState() {
    super.initState();
    if (widget.open) show();
  }

  void show() {
    portal.show();
    if (widget.face.date) {
      // Autofocus alone does not transfer focus from a keyboard-opened trigger.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !widget.open || scope.context == null) return;
        scope.requestFocus();
        widget.focusCalendar(scope);
      });
    }
  }

  @override
  void didUpdateWidget(NativePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.open) {
        show();
      } else {
        portal.hide();
        if (!outside && !widget.disabled && focus.canRequestFocus) {
          focus.requestFocus();
        }
      }
      outside = false;
    });
  }

  @override
  void dispose() {
    scope.dispose();
    trigger.dispose();
    super.dispose();
  }

  void close() => widget.panel.onClose?.call();

  @override
  Widget build(BuildContext context) {
    final panel = widget.panel;
    final field = widget.face.field;
    final dismissible = widget.open && panel.onClose != null;
    return PopScope(
      canPop: !dismissible,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && dismissible) close();
      },
      child: CallbackShortcuts(
        bindings: {
          if (dismissible)
            const SingleActivator(LogicalKeyboardKey.escape): close,
        },
        child: OverlayPortal.overlayChildLayoutBuilder(
          controller: portal,
          overlayChildBuilder: (context, info) {
            if (!widget.open) return const SizedBox.shrink();
            final anchor = MatrixUtils.transformRect(
              info.childPaintTransform,
              Offset.zero & info.childSize,
            );
            final insets = WindowInsets.of(context).obscured;
            final viewport = insets.deflateRect(Offset.zero & info.overlaySize);
            if (dismissible && !viewport.overlaps(anchor)) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || !widget.open || widget.panel != panel) return;
                outside = true;
                close();
              });
              return const SizedBox.shrink();
            }
            return CustomSingleChildLayout(
              delegate: _Placement(anchor, widget.face, insets),
              child: TapRegion(
                groupId: this,
                child: FocusScope(
                  node: scope,
                  autofocus: true,
                  child: Semantics(
                    container: true,
                    explicitChildNodes: true,
                    role: SemanticsRole.dialog,
                    identifier: panel.id,
                    label: panel.title ?? panel.defaultLabel,
                    child: _surface(
                      field,
                      widget.face.date,
                      widget.face.date
                          ? widget.render(CalendarPopup(child: panel.child!))
                          : _Options(widget),
                    ),
                  ),
                ),
              ),
            );
          },
          child: TapRegion(
            groupId: this,
            onTapOutside: !dismissible
                ? null
                : (_) {
                    outside = true;
                    close();
                  },
            child: widget.button(focus),
          ),
        ),
      ),
    );
  }
}

class _Placement extends SingleChildLayoutDelegate {
  final Rect anchor;
  final a.PickerFace face;
  final EdgeInsets insets;
  _Placement(this.anchor, this.face, this.insets);

  double get gap => switch (face.field.style) {
    a.ButtonStyleId.win95 => face.date ? 2 : 0,
    a.ButtonStyleId.ascii => face.date ? 8 : 0,
    a.ButtonStyleId.neucomic ||
    a.ButtonStyleId.neubrutalism => face.date ? 16 : 8,
    a.ButtonStyleId.neon => 8,
    _ => face.date ? 8 : 4,
  };

  double get above => anchor.top - gap - insets.top - 8;
  double below(Size size) =>
      size.height - anchor.bottom - gap - insets.bottom - 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final size = constraints.biggest;
    final available = math.max(0.0, size.width - insets.horizontal - 16);
    final width = !face.date
        ? anchor.width.ceilToDouble()
        : switch (face.field.style) {
            a.ButtonStyleId.ascii => math.min(288.0, size.width * .88),
            a.ButtonStyleId.win95 => face.field.palette.isDark ? 280.0 : 289.0,
            a.ButtonStyleId.neon => math.min(320.0, anchor.width),
            a.ButtonStyleId.neucomic => anchor.width.clamp(211.0, 306.0),
            a.ButtonStyleId.neubrutalism => anchor.width.clamp(203.0, 312.0),
            _ => anchor.width.clamp(219.0, 302.0),
          };
    final height = math.max(0.0, size.height - insets.vertical - 16);
    return BoxConstraints.tightFor(width: math.min(width, available)).copyWith(
      maxHeight: math.min(
        math.max(48.0, math.max(above, below(size))),
        face.date ? height : math.min(320.0, height),
      ),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final up = below(size) < childSize.height && above > below(size);
    final top = up ? anchor.top - childSize.height - gap : anchor.bottom + gap;
    final minX = insets.left + 8, minY = insets.top + 8;
    return Offset(
      anchor.left.clamp(
        minX,
        math.max(minX, size.width - childSize.width - insets.right - 8),
      ),
      top.clamp(
        minY,
        math.max(minY, size.height - childSize.height - insets.bottom - 8),
      ),
    );
  }

  @override
  bool shouldRelayout(_Placement old) =>
      anchor != old.anchor || face != old.face || insets != old.insets;
}

extension on a.FieldFace {
  bool get printStyle => comic || brutal;
  bool get compact => shadcn || minimal;
  Color get printEdge => Color(
    comic
        ? palette.isDark
              ? 0xff111315
              : 0xff171717
        : palette.isDark
        ? 0xff080808
        : 0xff000000,
  );
}

Widget _surface(a.FieldFace field, bool date, Widget content) {
  final p = field.palette;
  final dark = p.isDark;
  final printStyle = field.printStyle;
  final pad = switch (field.style) {
    a.ButtonStyleId.ascii => date ? 16.0 : 22.4,
    a.ButtonStyleId.win95 => date ? 3.0 : 2.0,
    a.ButtonStyleId.neon => date ? 0.0 : 5.6,
    a.ButtonStyleId.neucomic ||
    a.ButtonStyleId.neubrutalism => date ? 0.0 : 6.0,
    _ => 0.0,
  };
  final radius = BorderRadius.circular(
    field.shadcn
        ? 8
        : field.neon && !date
        ? 4
        : 0,
  );
  final shift = dark ? 4.0 : 8.0;
  final fill = printStyle || date && field.classic
      ? Color(p.card)
      : date
      ? Color(p.background)
      : field.neon
      ? Color(p.card).withValues(alpha: .78)
      : Color(p.popover);
  final frame = BoxDecoration(
    color: fill,
    borderRadius: radius,
    border: printStyle
        ? Border.all(color: field.printEdge, width: field.comic ? 2 : 3)
        : !date && (field.neon || field.compact)
        ? Border.all(color: Color(p.border))
        : null,
  );
  final shadows = [
    if (field.comic) ...[
      BoxShadow(color: field.printEdge, offset: const Offset(3, 3)),
      BoxShadow(
        color: Color(dark ? 0xff55534d : 0xffded5c3),
        offset: const Offset(2, 2),
      ),
    ] else if (field.brutal)
      BoxShadow(color: field.printEdge, offset: Offset(shift, shift))
    else if (field.minimal)
      BoxShadow(color: Color(p.border).withValues(alpha: .45), spreadRadius: 1)
    else if (field.shadcn) ...[
      const BoxShadow(
        color: Color(0x1a000000),
        offset: Offset(0, 4),
        blurRadius: 6,
      ),
      const BoxShadow(
        color: Color(0x0f000000),
        offset: Offset(0, 2),
        blurRadius: 4,
      ),
    ] else if (field.neon && !date)
      const BoxShadow(
        color: Color(0x52000000),
        offset: Offset(0, 18),
        blurRadius: 48,
      ),
  ];
  Widget body = Material(
    type: MaterialType.transparency,
    child: SingleChildScrollView(
      primary: false,
      padding: EdgeInsets.all(pad),
      child: content,
    ),
  );
  if (field.classic) {
    body = CustomPaint(
      foregroundPainter: Win95Bevel(dark, false, 0),
      child: body,
    );
  }
  body = Container(decoration: frame, child: body);
  if (field.neon && !date) {
    body = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: body,
      ),
    );
  }
  return DecoratedBox(
    decoration: BoxDecoration(borderRadius: radius, boxShadow: shadows),
    child: body,
  );
}

class _Options extends StatefulWidget {
  final NativePicker picker;
  const _Options(this.picker);
  @override
  State<_Options> createState() => _OptionsState();
}

class _OptionsState extends State<_Options> {
  final searchFocus = FocusNode();
  final nodes = <a.Key, FocusNode>{};
  NativePicker get picker => widget.picker;
  a.FieldFace get field => picker.face.field;
  List<a.Widget> get content => picker.panel.children!;
  a.TextInput? get search {
    final first = content.firstOrNull;
    return first is a.TextInput && first != picker.footer ? first : null;
  }

  late final controller = TextEditingController(text: search?.value);
  bool isOption(a.Widget item) =>
      item is a.Button &&
      item.key != null &&
      item.label != null &&
      item.pressed != null &&
      item != picker.footer;
  Iterable<a.Button> get enabled =>
      content.where(isOption).cast<a.Button>().where((item) => item.enabled);

  @override
  void didUpdateWidget(_Options oldWidget) {
    super.didUpdateWidget(oldWidget);
    final keys = content.where(isOption).map((item) => item.key).toSet();
    nodes.removeWhere((key, node) {
      if (keys.contains(key)) return false;
      node.dispose();
      return true;
    });
  }

  @override
  void dispose() {
    searchFocus.dispose();
    controller.dispose();
    for (final node in nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void submit() => enabled.firstOrNull?.onPressed?.call();

  KeyEventResult navigate(FocusNode _, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (event is KeyUpEvent ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        keyboard.isShiftPressed ||
        searchFocus.hasFocus && !controller.value.composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (searchFocus.hasFocus &&
        (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter)) {
      submit();
      return KeyEventResult.handled;
    }
    final choices = enabled.map((item) => nodes[item.key]!).toList();
    if (choices.isEmpty) return KeyEventResult.ignored;
    final index = choices.indexWhere((node) => node.hasFocus);
    if (index < 0 && !searchFocus.hasFocus) return KeyEventResult.ignored;
    final next = switch (key) {
      LogicalKeyboardKey.arrowDown => (index + 1) % choices.length,
      LogicalKeyboardKey.arrowUp => index <= 0 ? choices.length - 1 : index - 1,
      LogicalKeyboardKey.home when index >= 0 => 0,
      LogicalKeyboardKey.end when index >= 0 => choices.length - 1,
      _ => null,
    };
    if (next == null) return KeyEventResult.ignored;
    final target = choices[next];
    target.requestFocus();
    if (target.context case final context?) Scrollable.ensureVisible(context);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final editor = search;
    final first = editor == null ? enabled.firstOrNull : null;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: navigate,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (editor != null) searchField(editor),
          Padding(
            padding: EdgeInsets.all(
              field.ascii || field.classic
                  ? 0
                  : field.compact
                  ? 4
                  : 8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in content)
                  if (item != editor && item != picker.footer)
                    if (item is a.Button && isOption(item))
                      option(item, item == first)
                    else
                      picker.render(item),
              ],
            ),
          ),
          if (picker.footer case final footer?) picker.render(footer),
        ],
      ),
    );
  }

  Widget searchField(a.TextInput input) {
    final f = field;
    final p = f.palette;
    final printStyle = f.printStyle;
    final plain = f.ascii || f.classic;
    final (outer, x, y, fill) = switch (f.style) {
      a.ButtonStyleId.ascii => (0.0, 6.4, 13.6, p.background),
      a.ButtonStyleId.win95 => (2.0, 6.4, 4.8, p.input),
      a.ButtonStyleId.neon => (5.6, 12.0, 6.2, p.card),
      a.ButtonStyleId.neucomic => (10.0, 12.0, 8.0, p.card),
      a.ButtonStyleId.neubrutalism => (10.0, 12.0, 8.0, p.muted),
      _ => (8.0, 8.0, 4.0, 0),
    };
    final edge = Color(printStyle || f.neon ? f.border : p.input);
    final style = f.textStyle.copyWith(
      fontSize: f.compact ? 14 : 16,
      height: f.neon ? 1.6 : null,
    );
    Widget bracket(String text) => ExcludeSemantics(
      child: Text(
        text,
        style: style.copyWith(color: Color(p.primary), fontSize: 21.6),
      ),
    );
    return Container(
      decoration: plain || f.neon
          ? null
          : BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Color(p.border),
                  width: f.brutal ? 2 : 1,
                ),
              ),
            ),
      padding: EdgeInsets.all(outer),
      child: Row(
        children: [
          if (f.ascii) bracket('['),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Color(fill),
                borderRadius: BorderRadius.circular(
                  f.shadcn
                      ? 6
                      : f.neon
                      ? 4
                      : 0,
                ),
                border: plain
                    ? null
                    : Border.all(color: edge, width: printStyle ? 2 : 1),
              ),
              child: TextField(
                focusNode: searchFocus,
                autofocus: true,
                controller: controller,
                textInputAction: TextInputAction.search,
                onChanged: input.onChanged,
                onEditingComplete: () {},
                onSubmitted: (_) => submit(),
                style: style,
                cursorColor: Color(f.ink),
                decoration: InputDecoration(
                  isDense: true,
                  visualDensity: VisualDensity.standard,
                  hintText: input.label,
                  hintStyle: style.copyWith(color: Color(f.hint)),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: x,
                    vertical: y,
                  ),
                ),
              ),
            ),
          ),
          if (f.ascii) bracket(']'),
        ],
      ),
    );
  }

  Widget option(a.Button item, bool first) {
    final f = field;
    final p = f.palette;
    final selected = item.pressed!;
    final printStyle = f.printStyle;
    final (x, y) = switch (f.style) {
      a.ButtonStyleId.ascii => (12.0, 5.6),
      a.ButtonStyleId.win95 => (8.0, 4.8),
      a.ButtonStyleId.neon => (9.6, 7.2),
      a.ButtonStyleId.neucomic || a.ButtonStyleId.neubrutalism => (14.0, 10.0),
      _ => (8.0, 6.0),
    };
    final (active, ink) = switch (f.style) {
      a.ButtonStyleId.ascii => (
        Colors.transparent,
        Color(p.secondaryForeground),
      ),
      a.ButtonStyleId.win95 => (
        Color(p.isDark && p.primary == 0xff000080 ? 0xff254f98 : p.primary),
        Color(p.primaryForeground),
      ),
      a.ButtonStyleId.neon => (
        Color(p.primary).withValues(alpha: .14),
        Color(p.isDark ? 0xff34d399 : 0xff065f46),
      ),
      a.ButtonStyleId.neucomic when selected => (
        Color(p.isDark ? 0xff383d44 : 0xffe5dfd2),
        Color(p.foreground),
      ),
      a.ButtonStyleId.neucomic ||
      a.ButtonStyleId.neubrutalism => (Color(p.muted), Color(p.foreground)),
      _ => (Color(p.accent), Color(p.accentForeground)),
    };
    bool highlighted(Set<WidgetState> states) =>
        selected ||
        states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.focused);
    final tall =
        f.ascii || f.classic && MediaQuery.sizeOf(context).width <= 600;
    final radius = BorderRadius.circular(
      f.shadcn
          ? 6
          : f.neon
          ? 4
          : f.comic
          ? 1
          : 0,
    );
    final style = f.textStyle.copyWith(
      fontSize: f.compact || printStyle ? 14 : 16,
      height: f.compact
          ? 20 / 14
          : f.comic
          ? 1.4
          : f.classic || f.brutal
          ? 1.2
          : 1.6,
      fontWeight: switch (f.style) {
        a.ButtonStyleId.neucomic =>
          selected ? FontWeight.w800 : FontWeight.w600,
        a.ButtonStyleId.neubrutalism =>
          selected ? FontWeight.w700 : FontWeight.w600,
        a.ButtonStyleId.ascii when selected => FontWeight.bold,
        _ => FontWeight.normal,
      },
    );
    return Semantics(
      key: ValueKey(item.key),
      selected: selected,
      child: Padding(
        padding: printStyle
            ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
            : EdgeInsets.zero,
        child: TextButton(
          focusNode: nodes.putIfAbsent(item.key!, FocusNode.new),
          autofocus: first,
          onPressed: item.enabled ? item.onPressed : null,
          style:
              TextButton.styleFrom(
                enableFeedback: false,
                animationDuration: Duration.zero,
                splashFactory: NoSplash.splashFactory,
                overlayColor: Colors.transparent,
                minimumSize: Size(0, tall ? 44 : 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.standard,
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(borderRadius: radius),
                padding: EdgeInsets.symmetric(horizontal: x, vertical: y),
              ).copyWith(
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => !item.enabled
                      ? Color(p.mutedForeground)
                      : highlighted(states)
                      ? ink
                      : Color(p.popoverForeground),
                ),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => highlighted(states) ? active : Colors.transparent,
                ),
                side: !printStyle
                    ? null
                    : WidgetStateProperty.resolveWith(
                        (states) => BorderSide(
                          color: highlighted(states)
                              ? f.printEdge
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                textStyle: WidgetStateProperty.resolveWith(
                  (states) => style.copyWith(
                    decoration: f.ascii && highlighted(states)
                        ? TextDecoration.underline
                        : TextDecoration.none,
                  ),
                ),
              ),
          child: ActionContent(
            child: Row(
              spacing: printStyle
                  ? 12
                  : f.ascii
                  ? 9.632
                  : 8,
              children: [
                if (item.icon case final icon?) picker.render(icon),
                Expanded(
                  child: Text(
                    item.label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (f.compact && selected)
                  ExcludeSemantics(
                    child: Text(
                      a.ArcaneIcon.check().character,
                      style: const TextStyle(
                        fontFamily: 'ArcaneLucide',
                        package: 'arcane_ui_flutter',
                        fontSize: 12,
                        height: 1,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
