import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/menu_face.dart';
import 'package:arcane_ui_flutter/src/browsing.dart' show NativeCommandRegion;
import 'package:arcane_ui_flutter/src/button_face.dart' show Win95Bevel;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Let the enclosing action handle taps, long presses and secondary clicks.
/// A nested SelectionArea can consume those gestures on text.
class ActionContent extends InheritedWidget {
  const ActionContent({required super.child, super.key});
  static bool contains(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ActionContent>() != null;
  @override
  bool updateShouldNotify(ActionContent oldWidget) => false;
}

class NativeMenu extends StatefulWidget {
  final a.ArcaneDropdownMenu menu;
  final Widget? fieldTrigger;
  final FocusNode? fieldFocus;
  final a.ArcaneTheme theme;
  final bool disabled;
  final Widget Function(a.Widget) render;
  final Widget Function(a.Button, FocusNode, bool) trigger;
  final a.VoidCallback? Function(a.MenuItemAction) resolve;
  const NativeMenu({
    required this.menu,
    this.fieldTrigger,
    this.fieldFocus,
    required this.theme,
    required this.disabled,
    required this.render,
    required this.trigger,
    required this.resolve,
    super.key,
  });

  @override
  State<NativeMenu> createState() => _NativeMenuState();
}

class _NativeMenuState extends State<NativeMenu> {
  final anchor = MenuController();
  final fallback = FocusNode(debugLabel: 'Menu trigger');
  FocusNode get trigger => widget.fieldFocus ?? fallback;
  final first = FocusNode(debugLabel: 'First menu choice');
  final last = FocusNode(debugLabel: 'Last menu choice');
  final selected = FocusNode(debugLabel: 'Selected menu choice');

  bool get custom =>
      widget.fieldTrigger != null || widget.menu.triggerLabel != null;
  bool get classic =>
      widget.theme.controls?.buttonStyle == a.ButtonStyleId.win95;
  OverlayEntry? modal;
  Rect bounds = Rect.zero;

  void removeModal() {
    modal?.remove();
    modal?.dispose();
    modal = null;
  }

  // An inline MenuAnchor places its popup in the trigger's semantics
  // subtree. Keep a named modal menu in its own entry so the drawer and
  // article behind it are inactive while the menu is being read.
  void insertModal(bool fromEnd) {
    final overlay = Overlay.of(context);
    final box = context.findRenderObject()! as RenderBox;
    final ancestor = overlay.context.findRenderObject();
    bounds = box.localToGlobal(Offset.zero, ancestor: ancestor) & box.size;
    final themes = InheritedTheme.capture(from: context, to: overlay.context);
    final entry = modal = OverlayEntry(
      builder: (_) => Positioned.fromRect(
        rect: bounds,
        child: BlockSemantics(
          child: themes.wrap(buildAnchor(const SizedBox.expand())),
        ),
      ),
    );
    overlay.insert(entry);
    final controlled = syncing;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || modal != entry) return;
      if (!enabled || (controlled && widget.menu.isOpen == false)) {
        removeModal();
        return;
      }
      syncing = controlled;
      try {
        open(fromEnd: fromEnd);
      } finally {
        syncing = false;
      }
    });
  }

  bool available(a.ArcaneMenuItem item) => switch (item) {
    a.MenuItemAction() => widget.resolve(item) != null,
    a.MenuItemSubmenu() => !item.disabled && item.children.any(available),
    _ => item.enabled,
  };

  bool get enabled =>
      !widget.disabled &&
      widget.menu.enabled &&
      widget.menu.items.any(available);

  @override
  void initState() {
    super.initState();
    if (widget.menu.isOpen ?? widget.menu.initiallyOpen) {
      syncVisibility(initial: true);
    }
  }

  @override
  void didUpdateWidget(NativeMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.menu.isOpen != null ||
        oldWidget.menu.isOpen != null ||
        !enabled) {
      syncVisibility();
    }
  }

  bool syncing = false;
  bool showing = false;

  // MenuController requires a mounted anchor. Resolve the latest request
  // after layout so an older scheduled open cannot revive a disabled menu.
  void syncVisibility({bool initial = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final visible =
          enabled &&
          (widget.menu.isOpen ?? (initial && widget.menu.initiallyOpen));
      if (visible == showing) {
        if (visible) modal?.markNeedsBuild();
        return;
      }
      syncing = true;
      try {
        if (visible) {
          open();
        } else {
          anchor.close();
        }
      } finally {
        syncing = false;
      }
    });
  }

  // The overlay stays mounted until its exit animation completes. Report
  // the direction change once, before a sibling can take focus.
  void visibilityChanged(AnimationStatus status) {
    final visible = status.isForwardOrCompleted;
    if (visible == showing) return;
    showing = visible;
    if (!visible && custom && mounted) {
      trigger.requestFocus();
      removeModal();
    }
    if (!syncing && mounted) widget.menu.onOpenChange?.call(visible);
  }

  @override
  void dispose() {
    removeModal();
    fallback.dispose();
    first.dispose();
    last.dispose();
    selected.dispose();
    super.dispose();
  }

  void open({bool fromEnd = false, Offset? position}) {
    if (!enabled) return;
    if (custom && modal == null) {
      insertModal(fromEnd);
      return;
    }
    trigger.requestFocus();
    if (!showing || position != null) anchor.open(position: position);
    // Touch users enter a branch by tapping without moving keyboard focus.
    if (!custom &&
        FocusManager.instance.highlightMode == FocusHighlightMode.touch) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !showing) return;
      final target = selected.context != null
          ? selected
          : fromEnd && last.context != null
          ? last
          : first;
      target.requestFocus();
      if (custom && target.context != null) {
        Scrollable.ensureVisible(target.context!, alignment: .5);
      }
    });
  }

  void toggle() {
    if (showing) {
      anchor.close();
      trigger.requestFocus();
    } else {
      open();
    }
  }

  double get widthLimit =>
      (MediaQuery.sizeOf(context).width - 24).clamp(0.0, 480.0);

  MenuStyle style({bool root = false}) {
    final theme = widget.theme;
    final width = root ? widget.menu.width : null;
    // Match the terminal's divider ink. Its default border can be the same
    // color as the page behind an open menu.
    final ascii = theme.controls?.buttonStyle == a.ButtonStyleId.ascii;
    final edge = ascii
        ? Color.lerp(
            Color(theme.colors.background),
            Color(theme.colors.accent),
            .56,
          )!
        : Color(theme.borderColor);
    final limit = widthLimit;
    final size = width?.clamp(0.0, limit);
    final minWidth = root && custom ? bounds.width.clamp(0.0, limit) : 0.0;
    return MenuStyle(
      elevation: theme.controls == null
          ? null
          : WidgetStatePropertyAll(theme.elevation),
      alignment: !root
          ? null
          : switch (widget.menu.alignment) {
              a.DropdownAlignment.left => Alignment.bottomLeft,
              a.DropdownAlignment.center => Alignment.bottomCenter,
              a.DropdownAlignment.right => Alignment.bottomRight,
            },
      minimumSize: WidgetStatePropertyAll(Size(size ?? minWidth, 0)),
      padding: classic ? const WidgetStatePropertyAll(EdgeInsets.zero) : null,
      maximumSize: WidgetStatePropertyAll(Size(size ?? limit, double.infinity)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(theme.radius),
        ),
      ),
      side: WidgetStatePropertyAll(
        classic
            ? BorderSide.none
            : BorderSide(
                color: edge,
                width: ascii && theme.borderWidth < 1 ? 1 : theme.borderWidth,
              ),
      ),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      backgroundColor: WidgetStatePropertyAll(
        Color(theme.colors.roles?.popover ?? theme.colors.surface),
      ),
    );
  }

  List<Widget> choices(List<a.ArcaneMenuItem> items, {bool root = false}) {
    final start = items.indexWhere(available);
    final end = items.lastIndexWhere(available);
    final checked = custom
        ? items.indexWhere(
            (item) => item is a.MenuItemRadio && item.selected && item.enabled,
          )
        : -1;
    return [
      for (final (index, item) in items.indexed)
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: root
                ? (widget.menu.width ?? widthLimit).clamp(0.0, widthLimit)
                : widthLimit,
          ),
          child: choice(
            item,
            !root
                ? null
                : index == checked
                ? selected
                : index == start
                ? first
                : index == end
                ? last
                : null,
          ),
        ),
    ];
  }

  Widget choice(a.ArcaneMenuItem item, FocusNode? node) {
    if (item is a.MenuItemSeparator) return const Divider(height: 12);
    if (item is a.MenuItemLabel) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(
          item.label,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      );
    }
    final theme = widget.theme;
    final colors = theme.colors;
    final destructive = item is a.MenuItemAction && item.destructive;
    final palette = colors.roles;
    bool highlighted(Set<WidgetState> states) =>
        classic &&
        palette != null &&
        (states.contains(WidgetState.focused) ||
            states.contains(WidgetState.hovered));
    final foreground = WidgetStateProperty.resolveWith<Color>(
      (states) => Color(
        states.contains(WidgetState.disabled)
            ? colors.muted
            : highlighted(states)
            ? palette!.primaryForeground
            : destructive
            ? colors.textInk(colors.fill(a.ButtonVariant.destructive))
            : palette?.popoverForeground ?? colors.ink,
      ),
    );
    final buttonStyle = ButtonStyle(
      animationDuration: Duration.zero,
      padding: classic
          ? const WidgetStatePropertyAll(EdgeInsets.fromLTRB(8, 2, 22, 2))
          : null,
      textStyle: theme.controls?.buttonStyle == null
          ? null
          : WidgetStatePropertyAll(
              TextStyle(
                fontFamily: theme.font,
                fontSize: classic ? 16 : 14,
                fontWeight: classic ? FontWeight.w400 : FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
      backgroundColor: classic
          ? WidgetStateProperty.resolveWith(
              (states) => highlighted(states)
                  ? Color(palette!.primary)
                  : Colors.transparent,
            )
          : null,
      enableFeedback: false,
      overlayColor: noOverlay,
      splashFactory: NoSplash.splashFactory,
      backgroundBuilder: buttonFeedback(theme, a.ButtonVariant.ghost),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(theme.radius),
        ),
      ),
      minimumSize: WidgetStatePropertyAll(Size.square(theme.targetSize)),
      foregroundColor: foreground,
    );
    final shortcut = switch (item) {
      a.MenuItemAction(:final shortcut) ||
      a.MenuItemCheckbox(:final shortcut) => shortcut,
      _ => null,
    };
    final description = item is a.MenuItemAction ? item.description : null;
    final label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.label),
        if (shortcut != null)
          Text(shortcut, style: TextStyle(fontSize: theme.bodySize * .8)),
        if (description != null)
          Text(
            description,
            style: TextStyle(
              color: Color(colors.muted),
              fontSize: theme.bodySize * .875,
            ),
          ),
      ],
    );
    final icon = item.icon == null ? null : widget.render(item.icon!);
    final close = !widget.menu.keepOpenOnAction;
    final marked = icon == null
        ? label
        : Row(
            children: [
              icon,
              const SizedBox(width: 6),
              Expanded(child: label),
            ],
          );
    final checked = switch (item) {
      a.MenuItemRadio() => item.selected,
      a.MenuItemCheckbox() => item.checked,
      _ => null,
    };
    if (checked != null && (custom || theme.controls?.buttonStyle != null)) {
      final radio = item is a.MenuItemRadio;
      // Keep the check state, label, focus and tap action on one node.
      // MenuItemButton merges only its own descendants.
      return MergeSemantics(
        child: Semantics(
          label: item.label,
          checked: checked,
          inMutuallyExclusiveGroup: radio,
          child: MenuItemButton(
            focusNode: node,
            // Selection marks follow the label. Submenu arrows keep the
            // theme's normal icon color.
            style: buttonStyle.copyWith(iconColor: foreground),
            closeOnActivate: close,
            onPressed: item.enabled ? item.activate : null,
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    child: !checked
                        ? null
                        : radio
                        ? Icon(Icons.circle, size: classic ? 7 : 9)
                        : const Icon(Icons.check, size: 14),
                  ),
                  const SizedBox(width: 6),
                  Flexible(child: marked),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return switch (item) {
      a.MenuItemSubmenu() => _Branch(
        key: ValueKey(item.id ?? item.label),
        style: buttonStyle,
        menuStyle: style(),
        node: node,
        items: available(item) ? choices(item.children) : const [],
        icon: icon,
        label: label,
      ),
      a.MenuItemCheckbox() => CheckboxMenuButton(
        focusNode: node,
        style: buttonStyle,
        value: item.checked,
        onChanged: item.enabled ? (_) => item.activate() : null,
        closeOnActivate: close,
        child: marked,
      ),
      a.MenuItemRadio() => RadioMenuButton<String>(
        focusNode: node,
        style: buttonStyle,
        value: item.value,
        groupValue: item.selected ? item.value : null,
        onChanged: item.enabled ? (_) => item.activate() : null,
        closeOnActivate: close,
        child: marked,
      ),
      _ => MenuItemButton(
        focusNode: node,
        style: buttonStyle,
        leadingIcon: icon,
        closeOnActivate: close,
        onPressed: item is a.MenuItemAction ? widget.resolve(item) : null,
        child: item is a.MenuItemAction && item.destination != null
            ? Semantics(link: true, child: label)
            : label,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.menu;
    final contextual = menu is a.ArcaneContextMenu;
    final source = menu.trigger;
    final child = custom
        ? Semantics(
            label: menu.triggerLabel,
            button: true,
            enabled: enabled,
            child: Material(
              type: MaterialType.transparency,
              child: SurfaceAction(
                focusNode: trigger,
                theme: widget.theme,
                card: a.CardVariant.ghost,
                onTap: enabled ? toggle : null,
                child: Semantics(
                  label: menu.triggerDescription,
                  excludeSemantics: menu.triggerDescription != null,
                  child: ActionContent(
                    child: widget.fieldTrigger ?? widget.render(source),
                  ),
                ),
              ),
            ),
          )
        : menu.inMenubar && widget.theme.controls?.buttonStyle != null
        ? _triggerFace(
            MenuFace(widget.theme),
            menu.triggerButton(toggle).label ?? '',
            trigger,
            enabled ? toggle : null,
          )
        : contextual && source is! a.Button
        ? Focus(
            focusNode: trigger,
            canRequestFocus: enabled,
            child: widget.render(source),
          )
        : widget.trigger(
            menu.triggerButton(toggle),
            trigger,
            !enabled && !(contextual && source is a.Button && source.enabled),
          );
    if (custom) {
      return Semantics(
        expanded: menu.isOpen ?? showing,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => open(),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                open(fromEnd: true),
          },
          child: child,
        ),
      );
    }
    return buildAnchor(child);
  }

  Widget buildAnchor(Widget child) {
    final menu = widget.menu;
    final contextual = menu is a.ArcaneContextMenu;
    final entries = [
      ...choices(menu.items, root: true),
      if (menu.footer != null)
        Padding(
          padding: const EdgeInsets.all(12),
          child: widget.render(menu.footer!),
        ),
    ];
    Widget panel() {
      Widget content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: entries,
      );
      if (classic) {
        content = CustomPaint(
          foregroundPainter: Win95Bevel(
            widget.theme.colors.roles?.isDark ?? false,
            false,
            0,
          ),
          child: Padding(padding: const EdgeInsets.all(2), child: content),
        );
      }
      if (menu.menuLabel != null) {
        content = Semantics(
          container: true,
          explicitChildNodes: true,
          label: menu.menuLabel,
          onDismiss: anchor.close,
          child: NativeCommandRegion(child: content),
        );
      }
      return content;
    }

    return MenuAnchor(
      controller: anchor,
      consumeOutsideTap: custom,
      onAnimationStatusChanged: visibilityChanged,
      crossAxisUnconstrained: false,
      childFocusNode: trigger,
      style: style(root: true),
      menuChildren: classic || menu.menuLabel != null ? [panel()] : entries,
      builder: (context, controller, _) => Semantics(
        expanded: controller.isOpen,
        child: CallbackShortcuts(
          bindings: {
            if (contextual && enabled) ...{
              const SingleActivator(LogicalKeyboardKey.contextMenu): () =>
                  open(),
              const SingleActivator(LogicalKeyboardKey.f10, shift: true): () =>
                  open(),
            } else if (!contextual) ...{
              const SingleActivator(LogicalKeyboardKey.arrowDown): () => open(),
              const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                  open(fromEnd: true),
            },
          },
          child: contextual && enabled
              ? GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onSecondaryTapUp: (details) =>
                      open(position: details.localPosition),
                  onLongPressStart: (details) =>
                      open(position: details.localPosition),
                  child: ActionContent(child: child),
                )
              : child,
        ),
      ),
    );
  }
}

class _Branch extends StatefulWidget {
  final MenuStyle menuStyle;
  final ButtonStyle style;
  final FocusNode? node;
  final List<Widget> items;
  final Widget? icon;
  final Widget label;
  const _Branch({
    required this.style,
    required this.menuStyle,
    required this.node,
    required this.items,
    required this.icon,
    required this.label,
    super.key,
  });

  @override
  State<_Branch> createState() => _BranchState();
}

class _BranchState extends State<_Branch> {
  final controller = MenuController();
  final fallback = FocusNode();
  FocusNode get node => widget.node ?? fallback;
  @override
  void dispose() {
    fallback.dispose();
    super.dispose();
  }

  void back() {
    controller.close();
    node.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    // Transfer focus before Flutter opens the branch. An action losing
    // focus closes its sibling menus, including a newly opened submenu.
    return Listener(
      onPointerDown: widget.items.isEmpty
          ? null
          : (_) {
              if (!node.hasFocus) {
                FocusScope.of(context).focusedChild?.unfocus();
                FocusManager.instance.applyFocusChangesIfNeeded();
              }
            },
      child: SubmenuButton(
        controller: controller,
        style: widget.style,
        menuStyle: widget.menuStyle,
        focusNode: node,
        menuChildren: [
          for (final item in widget.items)
            CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): back,
              },
              child: item,
            ),
        ],
        leadingIcon: widget.icon,
        child: widget.label,
      ),
    );
  }
}

/// A navigation disclosure keeps ordinary tab traversal inside its content.
class NativeNavDropdown extends StatefulWidget {
  final a.ArcaneNavDropdown menu;
  final a.ArcaneTheme theme;
  final bool disabled;
  final Widget Function(a.Widget) render;
  final Widget Function(a.Button, FocusNode) trigger;
  const NativeNavDropdown({
    required this.menu,
    required this.theme,
    required this.disabled,
    required this.render,
    required this.trigger,
    super.key,
  });
  @override
  State<NativeNavDropdown> createState() => _NativeNavDropdownState();
}

class _NativeNavDropdownState extends State<NativeNavDropdown> {
  final controller = MenuController();
  final trigger = FocusNode();
  Timer? departure;
  bool transient = false;
  @override
  void dispose() {
    departure?.cancel();
    trigger.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(NativeNavDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.disabled && controller.isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.disabled) controller.close();
      });
    }
  }

  void close() {
    controller.close();
    trigger.requestFocus();
  }

  void toggle() {
    departure?.cancel();
    if (controller.isOpen && !transient) {
      close();
    } else {
      transient = false;
      trigger.requestFocus();
      controller.open();
    }
  }

  Widget watch(Widget child, {bool launch = false}) => MouseRegion(
    onEnter: (event) {
      departure?.cancel();
      if (launch &&
          event.kind == PointerDeviceKind.mouse &&
          !widget.disabled &&
          !controller.isOpen) {
        transient = true;
        controller.open();
      }
    },
    onExit: (_) {
      if (!transient) return;
      departure?.cancel();
      departure = Timer(const Duration(milliseconds: 180), () {
        if (mounted && transient && controller.isOpen) controller.close();
      });
    },
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final w = widget.menu;
    final theme = widget.theme;
    final width = w.width.clamp(
      0.0,
      (MediaQuery.sizeOf(context).width - 24).clamp(0.0, double.infinity),
    );
    return MenuAnchor(
      controller: controller,
      childFocusNode: trigger,
      crossAxisUnconstrained: false,
      style: MenuStyle(
        elevation: theme.controls == null
            ? null
            : WidgetStatePropertyAll(theme.elevation),
        alignment: w.alignRight ? Alignment.bottomRight : Alignment.bottomLeft,
        backgroundColor: WidgetStatePropertyAll(Color(theme.colors.surface)),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(theme.radius),
          ),
        ),
        side: WidgetStatePropertyAll(
          BorderSide(color: Color(theme.borderColor), width: theme.borderWidth),
        ),
      ),
      menuChildren: [
        watch(
          SizedBox(
            width: width,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Focus(
                canRequestFocus: false,
                onFocusChange: (active) {
                  if (active) transient = false;
                },
                child: widget.render(w.panel(close)),
              ),
            ),
          ),
        ),
      ],
      builder: (context, controller, _) => Semantics(
        expanded: controller.isOpen,
        child: watch(
          widget.theme.controls?.buttonStyle == null
              ? widget.trigger(w.trigger(toggle), trigger)
              : _triggerFace(
                  MenuFace(widget.theme, nav: true),
                  w.label,
                  trigger,
                  widget.disabled ? null : toggle,
                ),
          launch: true,
        ),
      ),
    );
  }
}

Widget _triggerFace(
  MenuFace f,
  String label,
  FocusNode node,
  VoidCallback? press,
) {
  final colors = f.theme.colors;
  final inline = f.neon && !f.nav;
  final dark = colors.roles?.isDark == true;
  return TextButton(
    focusNode: node,
    onPressed: press,
    style:
        TextButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
          overlayColor: Colors.transparent,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: Size(0, f.height),
          padding: EdgeInsets.symmetric(horizontal: f.padding + f.edge),
          foregroundColor: Color(f.nav ? colors.muted : colors.ink),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(inline ? 3 : f.radius),
          ),
          textStyle: TextStyle(
            fontFamily: f.font,
            fontSize: f.size,
            fontWeight: FontWeight.values[f.weight ~/ 100 - 1],
            height: f.line / f.size,
            letterSpacing: f.tracking,
          ),
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.pressed)
                ? Color(colors.roles?.muted ?? colors.surface)
                : inline
                ? Color(dark ? 0xff6b6b6b : 0xffefefef)
                : Colors.transparent,
          ),
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? BorderSide(color: Color(colors.focusRing), width: 2)
                : inline && !dark
                ? const BorderSide(color: Color(0xff767676))
                : BorderSide.none,
          ),
        ),
    child: Wrap(
      spacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (f.classic && !f.nav && label.isNotEmpty)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: label.characters.first,
                  style: const TextStyle(decoration: TextDecoration.underline),
                ),
                TextSpan(text: label.characters.skip(1).toString()),
              ],
            ),
            semanticsLabel: label,
          )
        else
          Text(f.caption(label)),
        if (f.nav)
          ExcludeSemantics(
            child: Transform.translate(
              offset: Offset(0, f.ascii ? 1 : -1),
              child: SizedBox(
                width: 12,
                child: Text(
                  f.ascii ? '⌄' : a.ArcaneIcon.chevronDown().character,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: f.ascii ? f.font : 'ArcaneLucide',
                    fontSize: 12,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
