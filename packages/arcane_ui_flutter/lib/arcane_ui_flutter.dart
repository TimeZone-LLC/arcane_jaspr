import 'dart:convert';
import 'dart:ui' show FontFeature, SemanticsRole, SemanticsValidationResult;

import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/button_face.dart';
import 'package:arcane_ui_flutter/src/choice_face.dart';
import 'package:arcane_ui_flutter/src/calendar.dart';
import 'package:arcane_ui_flutter/src/sidebar.dart';
import 'package:arcane_ui_flutter/src/pagination.dart';
import 'package:arcane_ui_flutter/src/disclosure.dart';
import 'package:arcane_ui_flutter/src/toggle.dart';
import 'package:arcane_ui_flutter/src/box.dart';
import 'package:arcane_ui_flutter/src/window_insets.dart';
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:arcane_ui_flutter/src/panel.dart';
import 'package:arcane_ui_flutter/src/picker.dart';
import 'package:arcane_ui_flutter/src/gallery.dart';
import 'package:arcane_ui_flutter/src/flexi_cards.dart';
import 'package:arcane_ui_flutter/src/card_image.dart';
import 'package:arcane_ui_flutter/src/carousel.dart';
import 'package:arcane_ui_flutter/src/slot_counter.dart';
import 'package:arcane_ui_flutter/src/minimalism.dart';
import 'package:arcane_ui_flutter/src/floating.dart';
import 'package:arcane_ui_flutter/src/menu.dart';
import 'package:arcane_ui_flutter/src/otp.dart';
import 'package:arcane_ui_flutter/src/avatar.dart';
import 'package:arcane_ui_flutter/src/structure.dart';
import 'package:arcane_ui_flutter/src/tables.dart';
import 'package:arcane_ui_flutter/src/resizable.dart';
import 'package:arcane_ui_flutter/src/range_slider.dart';
import 'package:arcane_ui_flutter/src/selectable_text.dart';
import 'package:arcane_ui_flutter/src/screens.dart';
import 'package:arcane_ui_flutter/src/toast.dart';
import 'package:arcane_ui_flutter/src/browsing.dart';
import 'package:arcane_ui_flutter/src/breadcrumbs.dart';
import 'package:arcane_ui_flutter/src/feedback.dart';
import 'package:arcane_ui_flutter/src/labels.dart';
import 'package:arcane_ui_flutter/src/meters.dart';
import 'package:arcane_ui_flutter/src/alert.dart';
import 'package:arcane_ui_flutter/src/field_feedback.dart';
import 'package:arcane_ui_flutter/src/field_face.dart';
import 'package:flutter/material.dart' as h;
import 'package:flutter/services.dart'
    show
        SystemNavigator,
        SystemUiOverlayStyle,
        LogicalKeyboardKey,
        FilteringTextInputFormatter,
        LengthLimitingTextInputFormatter;
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/label_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/picker_face.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui_flutter/src/card_face.dart';
import 'package:arcane_ui/toggle_face.dart';
import 'package:arcane_ui_flutter/src/scene.dart';
import 'package:arcane_ui_flutter/src/services.dart';
export 'package:arcane_ui_flutter/src/services.dart';

/// Return a local path for an accepted platform link, or null to decline it.
typedef LinkDecoder = Uri? Function(Uri uri);

Uri? localRoute(Uri value) =>
    !value.hasScheme && !value.hasAuthority && value.hasAbsolutePath
    ? value
    : null;

class ArcaneApp extends h.StatelessWidget {
  final a.Widget child;
  final a.PlatformServices? services;
  final a.SlotRegistry<h.Widget>? slots;
  final String? restorationScopeId;
  final LinkDecoder decodeLink;
  const ArcaneApp({
    required this.child,
    this.services,
    this.slots,
    this.restorationScopeId,
    this.decodeLink = localRoute,
    super.key,
  });

  @override
  h.Widget build(h.BuildContext context) => h.RootRestorationScope(
    restorationId: restorationScopeId,
    child: _Root(this),
  );
}

class _Root extends h.StatefulWidget {
  final ArcaneApp app;
  const _Root(this.app);
  @override
  h.State<_Root> createState() => _AppState();
}

class _AppState extends h.State<_Root>
    with h.WidgetsBindingObserver, h.RestorationMixin {
  final navigator = h.GlobalKey<h.NavigatorState>();
  final history = a.MemoryHistory();
  final _stack = h.RestorableStringN(null);
  final _data = h.RestorableString('{}');
  final _values = <String, String>{};
  late final a.PlatformServices services;
  // The feedback builders capture the theme. Recreating these closures when
  // only the app child changes starts a spurious AnimatedTheme transition.
  final _fallbackTheme = controlTheme(h.ThemeData(), a.ArcaneTheme.shadcn);
  // Keep platform scroll physics, including iOS bounce, while preventing
  // Material's overscroll stretch or glow on pages and overlay panels.
  static final _scrollBehavior = const h.MaterialScrollBehavior().copyWith(
    overscroll: false,
  );
  Uri? _initial;
  @override
  String? get restorationId =>
      widget.app.restorationScopeId == null ? null : 'arcane';

  Uri? _decode(Uri? uri) {
    if (uri == null) return null;
    final route = widget.app.decodeLink(uri);
    return route == null ? null : localRoute(route);
  }

  @override
  void initState() {
    super.initState();
    final binding = h.WidgetsBinding.instance;
    _initial = _decode(
      Uri.tryParse(binding.platformDispatcher.defaultRouteName),
    );
    final source = widget.app.services ?? nativeServices();
    services = widget.app.restorationScopeId == null ? source : source.scoped();
    if (widget.app.restorationScopeId != null) {
      services.register(
        a.Operation.restoreSnapshot,
        (key) => a.Result.success(_values[key]),
      );
      services.register(a.Operation.writeSnapshot, (entry) {
        final updated = jsonEncode({..._values, entry.key: entry.value});
        if (utf8.encode(updated).length > 65536) {
          return const a.Result<void>.problem(
            a.ServiceStatus.failure,
            'Snapshot exceeds 64 KiB',
          );
        }
        _values[entry.key] = entry.value;
        _data.value = updated;
        return const a.Result<void>.success(null);
      });
    }
    binding.addObserver(this);
  }

  @override
  void restoreState(h.RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_stack, 'routes');
    registerForRestoration(_data, 'state');
    _values.clear();
    try {
      final values = jsonDecode(_data.value);
      if (values is Map<String, dynamic>) {
        for (final item in values.entries) {
          if (item.value is String) _values[item.key] = item.value as String;
        }
      }
    } on FormatException {
      _data.value = '{}';
    }
    history.onStackChanged = null;
    try {
      if (_stack.value != null) {
        final entries = jsonDecode(_stack.value!);
        if (entries is! List || entries.any((item) => item is! String)) {
          throw const FormatException('Invalid history');
        }
        history.restore(entries.cast<String>());
      } else if (!initialRestore) {
        history.restore(['/']);
      }
    } on FormatException {
      history.restore(['/']);
    }
    // The OS may launch an existing task from a fresh link.
    final start = _initial;
    _initial = null;
    if (start != null && start.toString() != '/' && start != history.location) {
      history.open(start);
    }
    history.onStackChanged = _save;
    _save();
  }

  // Predictive Back needs a decision before a gesture starts. The host
  // navigator sees overlays, while shared pages live in MemoryHistory.
  bool _hostCanPop = false;

  void _updateBack() {
    final lifecycle = h.WidgetsBinding.instance.lifecycleState;
    if (lifecycle == null || lifecycle == h.AppLifecycleState.detached) return;
    SystemNavigator.setFrameworkHandlesBack(_hostCanPop || history.canPop);
  }

  @override
  void didChangeAppLifecycleState(h.AppLifecycleState state) {
    if (state == h.AppLifecycleState.resumed) _updateBack();
  }

  void _save() {
    _updateBack();
    if (widget.app.restorationScopeId == null) return;
    final stack = history.snapshot();
    final encoded = jsonEncode(stack);
    _stack.value = utf8.encode(encoded).length <= 65536 ? encoded : null;
  }

  @override
  Future<bool> didPushRouteInformation(
    h.RouteInformation routeInformation,
  ) async {
    final target = _decode(routeInformation.uri);
    if (target == null) return false;
    if (target != history.location) history.open(target);
    return true;
  }

  @override
  Future<bool> didPopRoute() async {
    // Dismiss the active dialog, picker or panel before changing shared history.
    if (await navigator.currentState?.maybePop() ?? false) return true;
    if (!mounted || !history.canPop) return false;
    history.back();
    return true;
  }

  @override
  void dispose() {
    h.WidgetsBinding.instance.removeObserver(this);
    history.dispose();
    _stack.dispose();
    _data.dispose();
    super.dispose();
  }

  @override
  h.Widget build(h.BuildContext context) => h.MaterialApp(
    navigatorKey: navigator,
    theme: _fallbackTheme,
    scrollBehavior: _scrollBehavior,
    builder: WindowInsets.capture,
    onNavigationNotification: (notification) {
      _hostCanPop = notification.canHandlePop;
      _updateBack();
      return true;
    },
    debugShowCheckedModeBanner: false,
    // WidgetsApp prioritizes a platform link over initialRoute. Arcane
    // already applied the link to history, so the host needs only its root.
    onGenerateInitialRoutes: (_) => h.Navigator.defaultGenerateInitialRoutes(
      navigator.currentState!,
      h.Navigator.defaultRouteName,
    ),
    routes: {
      h.Navigator.defaultRouteName: (_) => h.Overlay.wrap(
        child: h.Scaffold(
          body: _Host(
            services,
            widget.app.slots,
          ).render(a.Routes(history: history, child: widget.app.child)),
        ),
      ),
    },
  );
}

class _Scope extends h.InheritedModel<Type> {
  final a.InheritedWidget value;
  const _Scope(this.value, {required super.child});
  @override
  bool isSupportedAspect(Object aspect) => aspect == value.runtimeType;
  @override
  bool updateShouldNotify(_Scope oldWidget) =>
      value.runtimeType != oldWidget.value.runtimeType ||
      value.updateShouldNotify(oldWidget.value);
  @override
  bool updateShouldNotifyDependent(_Scope oldWidget, Set<Type> dependencies) =>
      dependencies.contains(value.runtimeType) && updateShouldNotify(oldWidget);
}

a.BuildContext _context(h.BuildContext c, _Host host) => a.BuildContext(
  (type) {
    final scope = h.InheritedModel.inheritFrom<_Scope>(c, aspect: type);
    return scope?.value.runtimeType == type ? scope?.value : null;
  },
  reveal: () {
    if (c.mounted) h.Scrollable.ensureVisible(c);
  },
  services: host.services,
  readAppearance: () => (
    brightness: h.MediaQuery.platformBrightnessOf(c) == h.Brightness.dark
        ? a.Brightness.dark
        : a.Brightness.light,
    highContrast: h.MediaQuery.highContrastOf(c),
    reduceMotion: h.MediaQuery.disableAnimationsOf(c),
  ),
  confirm: (title, message) async =>
      await h.showDialog<bool>(
        context: c,
        builder: (dialog) => h.AlertDialog(
          title: h.Text(title),
          content: h.Text(message),
          actions: [
            h.TextButton(
              onPressed: () => h.Navigator.pop(dialog, false),
              child: const h.Text('Cancel'),
            ),
            h.FilledButton(
              onPressed: () => h.Navigator.pop(dialog, true),
              child: const h.Text('Confirm'),
            ),
          ],
        ),
      ) ??
      false,
  notify: (message) =>
      h.ScaffoldMessenger.of(c)
          .showSnackBar(h.SnackBar(content: h.Text(message))),
);

class _Host {
  final a.PlatformServices services;
  final a.SlotRegistry<h.Widget>? slots;
  _Host(this.services, this.slots);
  h.Widget render(a.Widget node) => _Node(
    this,
    node,
    key: node.key == null ? null : h.ValueKey((node.runtimeType, node.key)),
  );
}

class _Node extends h.StatelessWidget {
  final _Host host;
  final a.Widget node;
  const _Node(this.host, this.node, {super.key});
  @override
  h.Widget build(h.BuildContext context) {
    final w = node;
    final c = _context(context, host);
    if (w is a.StatefulWidget) {
      return _Mounted(host, w, key: h.ValueKey(w.runtimeType));
    }
    if (w is a.ArcaneAvatarGroup && w.intrinsic(c.theme)) {
      return nativeInitialsGroup(context, w, c.theme);
    }
    if (w
        case DatePickerControl(:final trigger) ||
            ComboboxControl(:final trigger)
        when trigger.face != null &&
            c.theme.controls?.buttonStyle != null &&
            c.theme.colors.roles != null) {
      return _primitive(w, host, c, context);
    }
    if (w is a.StatelessWidget) {
      return host.render(
        c.guard(
          () => switch (w) {
            a.ArcaneToggleButton() ||
            a.ArcaneToggleGroup() => renderToggle(w, c),
            _ => w.build(c),
          },
        ),
      );
    }
    if (w is a.InheritedWidget) {
      final scope = _Scope(w, child: host.render(w.child));
      if (w is a.Theme) return themed(w.data, scope);
      return scope;
    }
    if (w is a.PlatformSlot) {
      return host.slots?.build(w, host.render) ?? host.render(w.fallback);
    }
    return _primitive(w, host, c, context);
  }
}

class _Mounted extends h.StatefulWidget {
  final _Host host;
  final a.StatefulWidget node;
  const _Mounted(this.host, this.node, {super.key});
  @override
  h.State<_Mounted> createState() => _MountedState();
}

class _MountedState extends h.State<_Mounted> {
  late final a.StateBinding binding;
  @override
  void initState() {
    super.initState();
    binding = a.StateBinding(
      widget.node,
      _context(context, widget.host),
      setState,
    );
  }

  @override
  void didUpdateWidget(_Mounted oldWidget) {
    super.didUpdateWidget(oldWidget);
    binding.update(widget.node);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    binding.state.didChangeDependencies();
  }

  @override
  h.Widget build(h.BuildContext context) {
    final child = widget.host.render(binding.build());
    // A loose text disclosure fits its longer line. Keep its existing
    // state binding when switching between text and custom panel bodies.
    if (widget.node case a.ArcaneDisclosure(
      summary: a.Text(),
      child: a.Text(),
    )) {
      return h.IntrinsicWidth(child: child);
    }
    return child;
  }

  @override
  void dispose() {
    binding.dispose();
    super.dispose();
  }
}

h.Widget themed(a.ArcaneTheme theme, h.Widget child) =>
    _ThemedSurface(theme, child);

class _ThemedSurface extends h.StatefulWidget {
  const _ThemedSurface(this.theme, this.child);
  final a.ArcaneTheme theme;
  final h.Widget child;

  @override
  h.State<_ThemedSurface> createState() => _ThemedSurfaceState();
}

class _ThemedSurfaceState extends h.State<_ThemedSurface> {
  late h.ThemeData data = _materialTheme(widget.theme);

  // Preferences resolve to a new ArcaneTheme on each build. Keep the Material
  // theme and its feedback callbacks stable across unrelated content edits:
  // Flutter replaces descendant scroll positions on theme notifications.
  static Record _inputs(a.ArcaneTheme theme) => (
    theme.colors,
    theme.font,
    theme.name,
    theme.surfaceStyle,
    theme.radius,
    theme.reducedMotion,
  );

  @override
  void didUpdateWidget(_ThemedSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_inputs(widget.theme) != _inputs(oldWidget.theme)) {
      data = _materialTheme(widget.theme);
    }
  }

  @override
  h.Widget build(h.BuildContext context) {
    final theme = widget.theme;
    final p = theme.colors;
    // The outer MaterialApp uses a fallback theme. Choose system icons from
    // the surface actually painted behind the status and navigation bars.
    final background = h.Color(p.background);
    final brightness = h.ThemeData.estimateBrightnessForColor(background);
    final icons = brightness == h.Brightness.dark
        ? h.Brightness.light
        : h.Brightness.dark;
    return h.Theme(
      data: data,
      child: h.AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: background,
          statusBarBrightness: brightness,
          statusBarIconBrightness: icons,
          systemNavigationBarColor: background,
          systemNavigationBarIconBrightness: icons,
        ),
        child: h.Material(
          color: background,
          textStyle: data.textTheme.bodyLarge?.copyWith(
            color: h.Color(p.ink),
            fontSize: theme.bodySize,
            fontFeatures:
                theme.controls?.buttonStyle == a.ButtonStyleId.minimalism
                ? const [FontFeature.tabularFigures()]
                : null,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

h.ThemeData _materialTheme(a.ArcaneTheme theme) {
  final p = theme.colors;
  final roles = p.roles;
  final surface = h.Color(p.surface);
  final scheme =
      h.ColorScheme.fromSeed(
        seedColor: h.Color(p.accent),
        brightness: surface.computeLuminance() < .4
            ? h.Brightness.dark
            : h.Brightness.light,
      ).copyWith(
        surface: surface,
        primary: h.Color(p.accent),
        onSurface: h.Color(p.ink),
        onPrimary: h.Color(p.onAccent),
        secondary: roles == null ? null : h.Color(roles.secondary),
        onSecondary: roles == null ? null : h.Color(roles.secondaryForeground),
        error: roles == null ? null : h.Color(roles.destructive),
        onError: roles == null ? null : h.Color(roles.destructiveForeground),
        outline: roles == null ? null : h.Color(roles.border),
      );
  final data = h.ThemeData(
    colorScheme: scheme,
    fontFamily: theme.font == 'sans-serif' ? null : theme.font,
  );
  return controlTheme(data, theme);
}

h.EdgeInsets? _insets(a.EdgeInsets? p) =>
    p == null ? null : h.EdgeInsets.fromLTRB(p.left, p.top, p.right, p.bottom);
h.Alignment _alignment(a.Alignment value) =>
    h.Alignment((value.index % 3) - 1.0, (value.index ~/ 3) - 1.0);

h.Axis _axis(a.Axis axis) =>
    axis == a.Axis.horizontal ? h.Axis.horizontal : h.Axis.vertical;
h.TextStyle _textStyle(
  a.TextStyle s, {
  bool paintBackground = true,
  bool evenLeading = true,
}) => h.TextStyle(
  inherit: s.inherit,
  color: s.color == null ? null : h.Color(s.color!.value),
  backgroundColor: !paintBackground || s.backgroundColor == null
      ? null
      : h.Color(s.backgroundColor!.value),
  fontSize: s.fontSize,
  fontFamily: s.fontFamily == 'sans-serif' ? null : s.fontFamily,
  fontFamilyFallback:
      s.fontFamilyFallback ??
      (s.fontFamily == 'Courier New' || s.fontFamily == 'Courier'
          ? const ['monospace']
          : null),
  fontWeight: s.fontWeight == null
      ? null
      : h.FontWeight.values[s.fontWeight!.index],
  fontStyle: s.fontStyle == null
      ? null
      : s.fontStyle == a.FontStyle.normal
      ? h.FontStyle.normal
      : h.FontStyle.italic,
  letterSpacing: s.letterSpacing,
  wordSpacing: s.wordSpacing,
  fontFeatures: switch (s.tabularFigures) {
    true => const [FontFeature.tabularFigures()],
    false => const [FontFeature.disable('tnum')],
    null => null,
  },
  // CSS splits extra line height equally above and below the font.
  // Proportional leading shifts tight titles up and loose prose down.
  leadingDistribution: evenLeading && s.height != null && s.height! > 0
      ? h.TextLeadingDistribution.even
      : null,
  height: s.height == 0 ? null : s.height,
  decoration: switch (s.decoration) {
    a.TextDecoration.none => h.TextDecoration.none,
    a.TextDecoration.underline => h.TextDecoration.underline,
    a.TextDecoration.overline => h.TextDecoration.overline,
    a.TextDecoration.lineThrough => h.TextDecoration.lineThrough,
    null => null,
  },
  decorationColor: s.decorationColor == null
      ? null
      : h.Color(s.decorationColor!.value),
  overflow: s.overflow == null
      ? null
      : h.TextOverflow.values.byName(s.overflow!.name),
);

h.Widget _primitive(
  a.Widget w,
  _Host host,
  a.BuildContext c,
  h.BuildContext context,
) {
  final render = host.render;
  final t = c.theme, p = t.colors;
  final radius = h.BorderRadius.circular(t.radius);
  late final groupDisabled = FieldSetState.disabledOf(context);
  if (w is a.LayoutBuilder) {
    return h.LayoutBuilder(
      builder: (ctx, b) {
        final media = h.MediaQuery.of(ctx);
        return render(
          c.guard(
            () => w.builder(
              c,
              a.BoxConstraints(
                minWidth: b.minWidth,
                minHeight: b.minHeight,
                maxWidth: b.hasBoundedWidth ? b.maxWidth : media.size.width,
                maxHeight: b.hasBoundedHeight ? b.maxHeight : media.size.height,
                keyboardInset: WindowInsets.of(ctx).keyboardHeight,
                textScale: media.textScaler.scale(16) / 16,
              ),
            ),
          ),
        );
      },
    );
  }
  if (w is CalendarWeekdays) {
    return h.Opacity(
      opacity: w.opacity,
      child: h.Row(
        spacing: w.effectiveSpacing,
        children: [
          for (final heading in w.children) h.Expanded(child: render(heading)),
        ],
      ),
    );
  }
  if (w is a.Flex) {
    final direction = w.effectiveDirection;
    final cross = w.effectiveCrossAxisAlignment;
    final horizontal = direction.axis == a.Axis.horizontal;
    bool automatic(a.Widget child) {
      final margin = switch (child) {
        a.ArcaneBox() => child.margin?.insets,
        a.Container() => child.margin,
        _ => null,
      };
      return margin is a.AutoMargin &&
          (horizontal ? margin.horizontal : margin.vertical);
    }

    // In a shrink-wrapped column the last action can use the preceding
    // gap as part of its hit target. Keep the gaps stable when actions
    // are inserted or removed so existing fields retain focus and drafts.
    final explicitGaps =
        direction == a.FlexDirection.column &&
        t.controls?.buttonStyle != null &&
        w.mainAxisSize == a.MainAxisSize.min &&
        w.effectiveSpacing > 0 &&
        w.effectiveMainAxisAlignment == a.MainAxisAlignment.start;
    final checkboxRows =
        explicitGaps && t.colors.roles != null && CheckboxInsets.matches(w)
        ? CheckboxInsets.rows(context, w)
        : null;
    final endsInButton =
        explicitGaps &&
        w.children.length > 1 &&
        w.children.last.runtimeType == a.Button;
    final lastFace = endsInButton
        ? ButtonRun.plainFace(w.children.last, t)
        : null;
    final leading = lastFace == null
        ? 0.0
        : buttonTapPadding(context, lastFace).clamp(0.0, w.effectiveSpacing);
    h.Widget flexChild(int index, a.Widget child) {
      if (checkboxRows != null) {
        final row = render(child);
        if (index == checkboxRows.length - 1 &&
            checkboxRows.last.bottom > 0 &&
            cross == a.CrossAxisAlignment.stretch &&
            t.controls?.buttonStyle == a.ButtonStyleId.shadcn &&
            child is a.ArcaneCheckbox &&
            (child.disabled || child.onChanged == null)) {
          return CheckboxInsets.lastRow(t, w, checkboxRows, row);
        }
        return CheckboxInsets(checkboxRows[index], key: row.key, child: row);
      }
      if (explicitGaps && child.runtimeType == a.Button) {
        final button = render(child);
        final gap = index == w.children.length - 1 ? leading : 0.0;
        return ButtonRun(gap, key: button.key, top: gap, child: button);
      }
      if (direction == a.FlexDirection.column &&
          index > 0 &&
          t.controls?.buttonStyle != null &&
          child is a.Gutter &&
          !child.horizontal) {
        final group = w.children[index - 1];
        if (group is! a.ButtonGroup || group.runtimeType != a.ButtonGroup) {
          return render(child);
        }
        // Unframed groups use the adjacent gutter for touch padding.
        // Framed ones already include it in the container below.
        final actions = group.build(c);
        if (actions is a.Wrap) {
          final padding = ButtonRun.surfacePadding(
            context,
            t,
            actions,
            h.EdgeInsets.only(bottom: child.size.pixels),
          );
          return h.SizedBox(height: padding!.bottom);
        }
      }
      return render(child);
    }

    h.Widget buildFlex(bool distribute) => h.Flex(
      direction: _axis(direction.axis),
      textDirection: direction == a.FlexDirection.rowReverse
          ? (h.Directionality.of(context) == h.TextDirection.ltr
                ? h.TextDirection.rtl
                : h.TextDirection.ltr)
          : null,
      verticalDirection: direction == a.FlexDirection.columnReverse
          ? h.VerticalDirection.up
          : h.VerticalDirection.down,
      mainAxisSize: h.MainAxisSize.values.byName(w.mainAxisSize.name),
      mainAxisAlignment: h.MainAxisAlignment.values.byName(
        w.effectiveMainAxisAlignment.name,
      ),
      crossAxisAlignment: h.CrossAxisAlignment.values.byName(cross.name),
      textBaseline: cross == a.CrossAxisAlignment.baseline
          ? h.TextBaseline.alphabetic
          : null,
      spacing: distribute || explicitGaps ? 0 : w.effectiveSpacing,
      children: [
        for (final (index, child) in w.children.indexed) ...[
          if (explicitGaps && checkboxRows == null && index > 0)
            h.SizedBox(
              height:
                  w.effectiveSpacing -
                  (index == w.children.length - 1 ? leading : 0),
            )
          else if (distribute && index > 0 && w.effectiveSpacing != 0)
            h.SizedBox(
              width: horizontal ? w.effectiveSpacing : null,
              height: horizontal ? null : w.effectiveSpacing,
            ),
          if (distribute && automatic(child)) const h.Spacer(),
          flexChild(index, child),
          if (distribute && automatic(child)) const h.Spacer(),
        ],
      ],
    );
    // A flex child receives unbounded main-axis constraints. Share the
    // parent's free space between automatic edges after ordinary gaps.
    if (w.mainAxisSize == a.MainAxisSize.min ||
        !w.children.any(automatic) ||
        w.children.any((child) => child is a.Flexible && child.flex > 0)) {
      return buildFlex(false);
    }
    return h.LayoutBuilder(
      builder: (_, bounds) => buildFlex(
        horizontal ? bounds.hasBoundedWidth : bounds.hasBoundedHeight,
      ),
    );
  }
  if (w is a.Flexible) {
    return h.Flexible(
      flex: w.flex,
      fit: w.fit == a.FlexFit.tight ? h.FlexFit.tight : h.FlexFit.loose,
      child: render(w.child),
    );
  }
  if (w is a.Wrap) {
    final horizontal = w.direction == a.Axis.horizontal;
    final text = h.Directionality.of(context);
    final inset = ButtonRun.sharedInset(w, t);
    final wrap = h.Wrap(
      direction: _axis(w.direction),
      alignment: h.WrapAlignment.values.byName(w.alignment.name),
      runAlignment: h.WrapAlignment.values.byName(w.runAlignment.name),
      crossAxisAlignment: h.WrapCrossAlignment.values.byName(
        w.crossAxisAlignment.name,
      ),
      textDirection: horizontal && w.reverse
          ? (text == h.TextDirection.ltr
                ? h.TextDirection.rtl
                : h.TextDirection.ltr)
          : text,
      verticalDirection: !horizontal && w.reverse
          ? h.VerticalDirection.up
          : h.VerticalDirection.down,
      spacing: w.spacing,
      runSpacing: w.runSpacing - inset,
      children: w.children.map(render).toList(),
    );
    final outer = context.dependOnInheritedWidgetOfExactType<ButtonRun>();
    return outer?.forRow == w
        ? ButtonRun(outer!.inset, top: outer.top, child: wrap)
        : ButtonRun(inset, child: wrap);
  }
  if (w is a.Stack) {
    return h.Stack(
      clipBehavior: w.clipOverflow == false ? h.Clip.none : h.Clip.hardEdge,
      children: w.children.map(render).toList(),
    );
  }
  if (w is a.Positioned) {
    return h.Positioned(
      left: w.left,
      right: w.right,
      top: w.top,
      bottom: w.bottom,
      width: w.width,
      height: w.height,
      child: render(w.child),
    );
  }
  if (w is a.Align) {
    return h.Align(alignment: _alignment(w.alignment), child: render(w.child));
  }
  if (w is a.AspectRatio) {
    final child = render(w.child);
    final radius = w is a.ArcaneAspectRatio ? w.clipRadius(t) : null;
    return h.AspectRatio(
      aspectRatio: w.aspectRatio,
      child: radius == null
          ? child
          : h.ClipRRect(
              borderRadius: h.BorderRadius.circular(radius),
              child: child,
            ),
    );
  }
  if (w is a.Container) {
    final b = w.constraints;
    final decoration = w.decoration;
    final border = decoration?.border;
    final alignment = w.alignment == null ? null : _alignment(w.alignment!);
    // Under Wrap's loose constraints, an aligned action label would otherwise
    // claim the entire row. Explicit widths and stretched parents still win.
    final fitLabel =
        alignment != null &&
        w.width == null &&
        w.child is a.Text &&
        ActionContent.contains(context);
    final original = _insets(w.padding);
    var padding = ButtonRun.surfacePadding(context, t, w.child, original);
    h.Widget? child = w.child == null ? null : render(w.child!);
    if (w is a.Padding &&
        original != null &&
        original.vertical > 0 &&
        t.controls?.buttonStyle != null &&
        t.colors.roles != null) {
      final group = CheckboxInsets.paddedGroup(w.child);
      if (group != null && group.effectiveSpacing > 0) {
        // Keep distant blank space outside the hit area on roomy surfaces.
        final edge = h.EdgeInsets.only(
          top: original.top.clamp(0.0, h.kMinInteractiveDimension / 2),
          bottom: original.bottom.clamp(0.0, h.kMinInteractiveDimension / 2),
        );
        child = CheckboxInsets(edge, group: group, child: child!);
        padding = original.copyWith(
          top: original.top - edge.top,
          bottom: original.bottom - edge.bottom,
        );
      }
    }
    // A solitary action may have all its padding below the label. Keep
    // that split inside its hit area so the button stays on its baseline.
    if (w.child case final a.Wrap row) {
      child = ButtonRun(
        ((original?.vertical ?? 0) - (padding?.vertical ?? 0)).clamp(
          0.0,
          double.infinity,
        ),
        top: (original?.top ?? 0) - (padding?.top ?? 0),
        forRow: row.children.length == 1 ? row : null,
        child: child!,
      );
    }
    final box = h.Container(
      width: w.width,
      height: w.height,
      padding: padding,
      margin: _insets(w.margin),
      decoration: decoration == null
          ? null
          : h.BoxDecoration(
              color: decoration.color == null
                  ? null
                  : h.Color(decoration.color!.value),
              borderRadius: decoration.borderRadius == null
                  ? null
                  : h.BorderRadius.circular(
                      decoration.borderRadius!.resolve(t),
                    ),
              border: border == null || border.width == 0
                  ? null
                  : border.dashed
                  ? DashedBorder(
                      h.BorderSide(
                        color: h.Color(border.color.value),
                        width: border.width,
                      ),
                    )
                  : h.Border.all(
                      color: h.Color(border.color.value),
                      width: border.width,
                    ),
              boxShadow: decoration.boxShadow
                  ?.map(
                    (s) => h.BoxShadow(
                      color: h.Color(s.color.value),
                      blurRadius: s.blurRadius,
                      spreadRadius: s.spreadRadius,
                      offset: h.Offset(s.offsetX, s.offsetY),
                    ),
                  )
                  .toList(),
            ),
      color: w.color == null ? null : h.Color(w.color!.value),
      alignment: fitLabel ? null : alignment,
      constraints: b == null
          ? null
          : h.BoxConstraints(
              minWidth: b.minWidth,
              maxWidth: b.maxWidth,
              minHeight: b.minHeight,
              maxHeight: b.maxHeight,
            ),
      child: fitLabel
          ? h.Align(alignment: alignment, widthFactor: 1, child: child)
          : child,
    );
    final margin = w.margin;
    if (margin is! a.AutoMargin) return box;
    return h.Align(
      alignment: margin.horizontal
          ? (margin.vertical ? h.Alignment.center : h.Alignment.topCenter)
          : h.AlignmentDirectional.centerStart,
      widthFactor: margin.horizontal ? null : 1,
      heightFactor: margin.vertical ? null : 1,
      child: box,
    );
  }
  if (w is a.SafeArea) return h.SafeArea(child: render(w.child));
  if (w is a.GalleryBoard) return NativeGalleryBoard(w, render);
  if (w is a.GalleryRegion) {
    return h.Semantics(
      container: true,
      explicitChildNodes: true,
      label: w.label,
      child: render(w.child),
    );
  }
  if (w is a.GalleryGrip) {
    return NativeGalleryGrip(w, render(a.ArcaneIcon.grip()));
  }
  if (w is a.MinimalismWidget) {
    final content = NativeMinimalism(
      w,
      t,
      render,
      key: h.ValueKey(w.runtimeType),
    );
    if (w is a.MinimalismText && w.style != null) {
      return h.DefaultTextStyle.merge(
        style: _textStyle(w.style!),
        child: content,
      );
    }
    return content;
  }
  if (w is a.FlexiCardRun) {
    return nativeFlexiCards(context, w, t, render, groupDisabled);
  }
  if (w is a.ArcaneSlotCounterRow) {
    if (w.counters.isEmpty) return const h.SizedBox.shrink();
    final children = w.counters.map(render).toList();
    if (w.wrap) {
      return h.Wrap(
        alignment: h.WrapAlignment.values.byName(w.justifyContent.name),
        spacing: w.gap,
        runSpacing: w.gap,
        children: children,
      );
    }
    return h.LayoutBuilder(
      builder: (context, bounds) => h.SingleChildScrollView(
        scrollDirection: h.Axis.horizontal,
        child: h.ConstrainedBox(
          constraints: h.BoxConstraints(
            minWidth: bounds.hasBoundedWidth ? bounds.maxWidth : 0,
          ),
          child: h.Row(
            mainAxisSize: h.MainAxisSize.min,
            mainAxisAlignment: h.MainAxisAlignment.values.byName(
              w.justifyContent.name,
            ),
            crossAxisAlignment: h.CrossAxisAlignment.start,
            spacing: w.gap,
            children: children,
          ),
        ),
      ),
    );
  }
  if (w is a.ArcaneSlotCounter) {
    return NativeSlotCounter(w, t, render, key: h.ValueKey(w.simulation));
  }
  if (w is a.CarouselTrack) {
    return NativeCarouselTrack(w, w.config.children.map(render).toList());
  }
  if (w is a.CarouselRegion) {
    return h.Semantics(
      container: true,
      explicitChildNodes: true,
      label: w.label,
      child: h.MouseRegion(
        onEnter: (_) => w.onHover(true),
        onExit: (_) => w.onHover(false),
        child: h.Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: w.onFocus,
          child: render(w.child),
        ),
      ),
    );
  }
  if (w is a.FloatingSurface) {
    return NativeFloating(
      w,
      render,
      (button, node) =>
          _button(context, button, t, render, groupDisabled, focusNode: node),
      t,
      groupDisabled,
    );
  }
  if (w is a.OnHover) {
    return h.MouseRegion(
      onEnter: (_) => w.action(true),
      onExit: (_) => w.action(false),
      child: render(w.child),
    );
  }
  if (w is a.OnGesture) {
    final action = groupDisabled ? null : w.action;
    return h.Semantics(
      button: true,
      enabled: action != null,
      onTap: action,
      child: h.CallbackShortcuts(
        bindings: {
          if (action != null && w.type != a.GestureType.press) ...{
            const h.SingleActivator(
              LogicalKeyboardKey.enter,
              includeRepeats: false,
            ): action,
            const h.SingleActivator(
              LogicalKeyboardKey.space,
              includeRepeats: false,
            ): action,
            if (w.type == a.GestureType.secondaryPress) ...{
              const h.SingleActivator(
                LogicalKeyboardKey.contextMenu,
                includeRepeats: false,
              ): action,
              const h.SingleActivator(
                LogicalKeyboardKey.f10,
                shift: true,
                includeRepeats: false,
              ): action,
            },
          },
        },
        child: SurfaceAction(
          theme: t,
          excludeFromSemantics: true,
          onTap: w.type == a.GestureType.press ? action : null,
          onSecondaryTap: w.type == a.GestureType.secondaryPress
              ? action
              : null,
          onDoubleTap: w.type == a.GestureType.doublePress ? action : null,
          onLongPress: w.type == a.GestureType.longPress ? action : null,
          child: ActionContent(child: render(w.child)),
        ),
      ),
    );
  }
  if (w is a.ScreenFrame) return NativeScreen(w.screen, render);
  if (w is a.ArcaneItem) {
    final action = a.linkAction(
      c,
      a.linkDestination(w.href),
      'link',
      navigate: w.onNavigate,
    );
    if (action == null) return render(w.child);
    return h.Semantics(
      link: true,
      child: SurfaceAction(
        theme: t,
        onTap: groupDisabled ? null : action,
        child: ActionContent(child: render(w.linkContent(t))),
      ),
    );
  }
  if (w is a.CommandRegion) return NativeCommandRegion(child: render(w.child));
  if (w is a.BreadcrumbTrail) {
    return breadcrumbs(w, c, render, disabled: groupDisabled);
  }
  if (w is a.NavigationRegion) {
    return h.Align(
      alignment: w.rightSide ? h.Alignment.topRight : h.Alignment.topLeft,
      widthFactor: 1,
      heightFactor: 1,
      child: h.SizedBox(
        width: w.width,
        child: h.Semantics(
          container: true,
          explicitChildNodes: true,
          label: w.label,
          child: render(w.child),
        ),
      ),
    );
  }
  if (w is a.NavigationAction) {
    h.Widget control = h.Semantics(
      selected: w.expanded == null ? w.selected : null,
      expanded: w.expanded,
      link: w.location != null,
      child: _button(
        context,
        w.button,
        t,
        render,
        groupDisabled,
        action: groupDisabled ? null : w.button.action(c),
      ),
    );
    if (w.tooltip != null) {
      control = h.Tooltip(
        message: w.tooltip!,
        excludeFromSemantics: true,
        child: control,
      );
    }
    return h.ExcludeFocusTraversal(excluding: !w.tabStop, child: control);
  }
  if (w is a.ArcaneTabBar) return NativeTabBar(w, render, t);
  if (w is a.ArcaneScrollArea) return NativeScrollArea(w, render(w.child), t);
  if (w is a.SingleChildScrollView) {
    return h.SingleChildScrollView(
      scrollDirection: _axis(w.scrollDirection),
      child: render(w.child),
    );
  }
  if (w is a.ListView) {
    return h.LayoutBuilder(
      builder: (_, bounds) => NativeVirtualList(
        w,
        bounds.constrainHeight(w.height),
        (_, i) => render(w.itemBuilder(c, i)),
      ),
    );
  }
  if (w is a.ArcaneDirection) {
    return h.Directionality(
      textDirection: switch (w.value) {
        a.ArcaneDirectionValue.ltr => h.TextDirection.ltr,
        a.ArcaneDirectionValue.rtl => h.TextDirection.rtl,
        a.ArcaneDirectionValue.auto => h.Directionality.of(context),
      },
      child: render(a.Collection(gap: 0, children: w.children)),
    );
  }
  if (w is a.ArcanePage) {
    return h.LayoutBuilder(
      builder: (context, b) {
        final available = b.hasBoundedWidth
            ? b.maxWidth
            : h.MediaQuery.sizeOf(context).width;
        return h.Align(
          alignment: h.Alignment.topCenter,
          heightFactor: 1,
          child: h.SizedBox(
            width: available.clamp(0.0, w.width.maxWidth),
            child: h.Semantics(
              container: true,
              explicitChildNodes: true,
              label: w.semanticLabel ?? w.title,
              identifier: w.id,
              child: h.Padding(
                padding: h.EdgeInsets.symmetric(
                  horizontal: w.inset(available),
                  vertical: w.standalone
                      ? (available * .03).clamp(20, 48)
                      : (available * .02).clamp(12, 24),
                ),
                child: render(w.content),
              ),
            ),
          ),
        );
      },
    );
  }
  if (w is a.ResizableLayout) return nativeResizable(w, render, t);
  if (w is a.DataTableView) {
    return nativeDataTable(w, render, t, disabled: groupDisabled);
  }
  if (w is a.StaticTable) return nativeTable(w, render, t);
  if (w is a.KeyValueTable) return nativeKeyValues(w, render, t);
  if (w is a.Carpet) return _grid(w.children, w.gap, w.columns, render);
  if (w is a.ResponsiveGrid) {
    return _grid(
      w.children,
      w.spacing,
      (width) => (w.columns ?? t.columns).at(width),
      render,
    );
  }
  if (w is a.Text) {
    final style = w.resolve(t);
    final decorated = w is a.TextSpan && w.decorated;
    final listing = w.whiteSpace == a.WhiteSpace.pre && w.data.contains('\n');
    final type = _textStyle(
      style,
      paintBackground: !decorated,
      evenLeading: !decorated && !listing,
    );
    // Plain listings and line numbers use the same fractional advances
    // as highlighted code. Preserve unbroken selection across newlines.
    final lines = listing
        ? codeLines(context, w.style, [w], (_) => type)
        : null;
    final alignment = w.textAlign == null
        ? null
        : h.TextAlign.values.byName(w.textAlign!.name);
    final text = lines == null
        ? h.Text(
            w.displayed,
            textAlign: alignment,
            maxLines: w.maxLines,
            softWrap: w.wrap,
            style: type,
          )
        : h.Text.rich(
            h.TextSpan(children: lines),
            textAlign: alignment,
            maxLines: w.maxLines,
            softWrap: w.wrap,
            style: type,
          );
    final content = h.Semantics(
      header: w.heading,
      excludeSemantics: w.excludeSemantics,
      child: w.selectable && !ActionContent.contains(context)
          ? NativeSelectableText(text)
          : text,
    );
    if (!decorated &&
        lines == null &&
        (w.role == a.TextRole.paragraph || w.heading)) {
      return fractionalBlock(context, w.style, content);
    }
    if (w is! a.TextSpan || !decorated) return content;
    final edge = w.border;
    return h.Container(
      padding: _insets(w.padding),
      decoration: h.BoxDecoration(
        color: style.backgroundColor == null
            ? null
            : h.Color(style.backgroundColor!.value),
        borderRadius: h.BorderRadius.circular(w.borderRadius),
        border: edge == null
            ? null
            : h.Border.all(color: h.Color(edge.color.value), width: edge.width),
      ),
      child: content,
    );
  }
  if (w is a.RichText) {
    // A mixed line needs one common baseline. Preserve the font metrics
    // used by inline boxes and the fractional code-line layout.
    final plain = w.children.every(
      (run) =>
          run is a.Text &&
          run.role != a.TextRole.code &&
          !(run is a.TextSpan && run.decorated),
    );
    h.TextStyle runStyle(a.TextStyle style) =>
        _textStyle(style, evenLeading: plain);
    final text = h.Text.rich(
      h.TextSpan(
        style: w.style == null ? null : runStyle(w.style!),
        children:
            codeLines(
              context,
              w.style,
              w.children,
              (run) => runStyle(run.resolve(t)),
            ) ??
            [
              for (final item in w.children)
                if (item is a.TextSpan && item.decorated)
                  h.WidgetSpan(
                    alignment: h.PlaceholderAlignment.baseline,
                    baseline: h.TextBaseline.alphabetic,
                    child: render(item),
                  )
                else if (item is a.Text)
                  h.TextSpan(
                    text: item.displayed,
                    semanticsLabel: item.excludeSemantics ? '' : null,
                    style: runStyle(item.resolve(t)),
                  )
                else
                  h.WidgetSpan(child: render(item)),
            ],
      ),
    );
    final selectable = ActionContent.contains(context)
        ? text
        : NativeSelectableText(text);
    final content =
        w.children.every(
          (run) =>
              run is a.Text &&
              run.whiteSpace != a.WhiteSpace.pre &&
              (run.role != a.TextRole.code ||
                  run is a.TextSpan && run.decorated),
        )
        ? fractionalBlock(context, w.style, selectable)
        : selectable;
    return switch (w.role) {
      a.TextRole.title ||
      a.TextRole.section ||
      a.TextRole.subsection ||
      a.TextRole.minorHeading => h.Semantics(header: true, child: content),
      _ => content,
    };
  }
  if (w is a.ArcaneCheckList) {
    if (w.items.isEmpty) return const h.SizedBox.shrink();
    return h.Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.list,
      child: h.Column(
        mainAxisSize: h.MainAxisSize.min,
        crossAxisAlignment: h.CrossAxisAlignment.values.byName(
          (w.alignItems ?? a.CrossAxisAlignment.start)
              .forAxis(a.Axis.vertical)
              .name,
        ),
        spacing: w.listGap ?? 12,
        children: [
          for (final row in w.rows)
            h.Semantics(
              container: true,
              role: SemanticsRole.listItem,
              child: render(row),
            ),
        ],
      ),
    );
  }
  if (w is a.ListMarker) {
    final size = h.MediaQuery.textScalerOf(context).scale(w.size);
    final color = h.Color(w.color.value);
    final marker = h.Container(
      width: size,
      height: size,
      alignment: h.Alignment.center,
      decoration: w.circular
          ? h.BoxDecoration(
              shape: h.BoxShape.circle,
              border: h.Border.all(color: color),
            )
          : null,
      child: h.Text(
        w.glyph.character,
        textScaler: h.TextScaler.noScaling,
        style: h.TextStyle(
          fontFamily: 'ArcaneLucide',
          package: 'arcane_ui_flutter',
          height: 1,
          fontSize: size * (w.circular ? .65 : .85),
          color: color,
          fontWeight: h.FontWeight.normal,
          decoration: h.TextDecoration.none,
        ),
      ),
    );
    return w.label == null
        ? h.ExcludeSemantics(child: marker)
        : h.Semantics(label: w.label, excludeSemantics: true, child: marker);
  }
  if (w is a.ArcaneGlyph) {
    return h.ExcludeSemantics(
      child: h.Text(
        w.character,
        textScaler: h.TextScaler.noScaling,
        style: h.TextStyle(
          fontFamily: 'ArcaneLucide',
          package: 'arcane_ui_flutter',
          height: 1,
          fontSize: w.size.pixels,
          fontWeight: h.FontWeight.normal,
          decoration: h.TextDecoration.none,
        ),
      ),
    );
  }
  if (w is a.Icon) {
    final ink = w.tint?.value ?? w.color?.resolve(p);
    final catalogue = w.catalogueSize != null;
    final icon = h.Text(
      w.glyph,
      semanticsLabel: w.label.isEmpty ? null : w.label,
      textScaler: catalogue ? h.TextScaler.noScaling : null,
      style: h.TextStyle(
        fontSize: w.size,
        fontFamily: catalogue ? 'ArcaneLucide' : null,
        package: catalogue ? 'arcane_ui_flutter' : null,
        fontWeight: catalogue ? h.FontWeight.normal : null,
        height: catalogue ? 1 : null,
        color: ink == null ? null : h.Color(ink),
      ),
    );
    return w.label.isEmpty ? h.ExcludeSemantics(child: icon) : icon;
  }
  if (w is a.ArcaneSkeleton) return nativeSkeleton(context, w, t);
  if (w is a.ArcaneSeparator) return nativeSeparator(w, t, render);
  if (w is a.ArcaneAvatar) return nativeAvatar(context, w, t, groupDisabled);
  if (w is a.ArcaneAvatarBadge) return nativeAvatarBadge(context, w, t);
  if (w is a.Image) return NativeImage(w);
  if (w is a.CardImage) return NativeCardImage(w);
  if (w is a.Card) {
    final style = CardFace.resolve(t, w);
    final radius = h.BorderRadius.circular(
      style?.radius ?? w.borderRadius ?? t.radius,
    );
    final fill = h.Color(style?.background ?? w.background(p));
    final action = groupDisabled
        ? null
        : w.onTap ??
              a.linkAction(
                c,
                w.destination,
                w.ariaLabel ?? 'link',
                navigate: w.onNavigate,
              );
    final padding =
        _insets(w.padding) ?? h.EdgeInsets.all(style?.padding ?? t.gap * 1.5);
    final borderWidth = style?.border ?? w.outlineWidth(t);
    final stylesheet = t.controls?.buttonStyle != null;
    // Material paints its border over the child. Flat stylesheet cards
    // also need to reserve that inset when they specify their own colors.
    final insetBorder =
        style != null || (stylesheet && w.variant == a.CardVariant.flat);
    final textStyle = stylesheet
        ? h.Theme.of(context).textTheme.bodyMedium?.copyWith(letterSpacing: 0)
        : null;
    h.Widget buildFace(a.Widget content) => h.Material(
      // The component stylesheets specify normal tracking for card labels.
      // Retain Material's default tracking outside those stylesheets.
      textStyle: textStyle,
      clipBehavior: w.clipContent ? h.Clip.antiAlias : h.Clip.none,
      color: fill,
      shape: h.RoundedRectangleBorder(
        borderRadius: radius,
        side: borderWidth == 0
            ? h.BorderSide.none
            : h.BorderSide(
                color: h.Color(
                  style?.edge ?? w.borderColor?.value ?? t.borderColor,
                ),
                width: borderWidth,
              ),
      ),
      child: h.Padding(
        padding: insetBorder
            ? padding + h.EdgeInsets.all(borderWidth)
            : padding,
        child: render(content),
      ),
    );
    final face = buildFace(style?.content(w) ?? w.content);
    final feedback = w.feedbackChild;
    final card = action == null && w.ariaLabel == null
        ? face
        : h.Semantics(
            link: w.destination != null,
            selected: w.currentPage ? true : null,
            button: action != null && w.destination == null,
            toggled: w.pressed,
            label: w.labelInContent ? null : w.ariaLabel,
            child: action == null
                ? face
                : SurfaceAction(
                    theme: t,
                    fill: fill,
                    card: w.variant,
                    parentPaintsFace: FlexiTile.owns(context, w),
                    feedbackChild: feedback == null
                        ? null
                        : () => ActionContent(child: buildFace(feedback())),
                    restingOffset: w.restingOffset,
                    feedbackOffset: w.feedbackOffset,
                    onTap: action,
                    borderRadius: radius,
                    child: ActionContent(child: face),
                  ),
          );
    final surface = w.fillWidth
        ? h.LayoutBuilder(
            builder: (_, bounds) => h.SizedBox(
              width: bounds.hasBoundedWidth ? bounds.maxWidth : null,
              child: card,
            ),
          )
        : card;
    if (style != null) return decorateCard(style, surface);
    if (!w.castsShadow || t.elevation <= 0) return surface;
    final shadow = h.BoxShadow(
      color: h.Color(t.shadowColor),
      blurRadius: t.shadowBlur,
      spreadRadius: t.shadowSpread,
    );
    if (w.background(p) >>> 24 != 0xff) {
      return h.CustomPaint(
        painter: OuterCardShadow(radius, shadow),
        child: surface,
      );
    }
    return h.DecoratedBox(
      decoration: h.BoxDecoration(borderRadius: radius, boxShadow: [shadow]),
      child: surface,
    );
  }
  if (w is a.ArcaneFieldSet) return fieldSet(context, w, render);
  if (w is a.ArcaneFieldLegend) {
    return h.Text(
      w.text,
      style: h.TextStyle(
        fontWeight: h.FontWeight.w600,
        fontSize: w.variant == a.FieldLegendVariant.legend
            ? t.bodySize * 1.125
            : t.bodySize,
      ),
    );
  }
  if (w is a.ArcaneFormField) return NativeField(w, render);
  if (w is a.FieldLayout) {
    return fieldLayout(w, render, t);
  }
  if (w is a.ArcaneFieldLabel) {
    return fieldLabel(
      context,
      w,
      a.ArcaneFieldScope.maybeOf(c),
      render,
      t.fieldFace(a.ButtonSize.md),
    );
  }
  if (w is a.ArcaneFieldDescription) {
    if (w.child != null) return render(w.child!);
    final face = t.fieldFace(a.ButtonSize.md);
    return h.Text(
      w.text!,
      style: face == null
          ? h.TextStyle(color: h.Color(p.muted))
          : h.TextStyle(
              color: h.Color(face.descriptionInk),
              fontWeight:
                  h.FontWeight.values[face.descriptionWeight ~/ 100 - 1],
              fontSize: face.descriptionSize,
              height: 1.5,
              letterSpacing: 0,
            ),
    );
  }
  if (w is a.ArcaneFieldError) {
    if (!w.hasContent) return const h.SizedBox.shrink();
    return h.Semantics(
      liveRegion: true,
      container: true,
      child: w.child != null
          ? render(w.child!)
          : h.Text(
              w.messages.join('\n'),
              style: h.TextStyle(
                color: h.Color(p.textInk(p.fill(a.ButtonVariant.destructive))),
              ),
            ),
    );
  }
  if (w is a.ArcaneStatusBadge) {
    final face = LabelFace.badge(t, w);
    if (face != null) return themedBadge(w, face, render);
    return statusBadge(w, t, render);
  }
  if (w is a.ToastStack) return NativeToastStack(w, render);
  if (w is a.ToastSurface) {
    return NativeToast(w, render(w.content), reducedMotion: t.reducedMotion);
  }
  if (w is a.AlertBody) {
    final face = AlertFace.resolve(t, w.alert);
    if (face != null) return themedAlert(w, face, render);
    return inlineAlert(w, t, render);
  }
  if (w is a.Badge) {
    return h.Align(
      alignment: h.Alignment.centerLeft,
      child: h.Chip(label: h.Text(w.label)),
    );
  }
  if (w is a.DisclosureContent) {
    final tree = t.controls?.buttonStyle != null;
    final branchWidth = tree ? 12.0 : 14.0;
    return h.Stack(
      fit: h.StackFit.passthrough,
      children: [
        h.Padding(
          padding: h.EdgeInsetsDirectional.only(
            start: w.showTreeLines ? 24 : 0,
          ),
          child: disclosureText(context, w.child, render(w.child)),
        ),
        if (w.showTreeLines)
          h.PositionedDirectional(
            start: tree ? 8 : 4,
            top: 0,
            bottom: 0,
            width: branchWidth,
            child: h.IgnorePointer(
              child: h.Center(
                child: h.ColoredBox(
                  color: h.Color(tree ? p.roles?.border ?? p.muted : p.muted),
                  child: h.SizedBox(width: branchWidth, height: 1),
                ),
              ),
            ),
          ),
      ],
    );
  }
  if (w is a.DisclosureTrigger) {
    if (w.face != null) {
      return styledDisclosureTrigger(w, t, render, groupDisabled);
    }
    final filled = w.variant == a.DisclosureVariant.filled;
    return h.MergeSemantics(
      child: h.Semantics(
        expanded: w.expanded,
        child: h.TextButton(
          onPressed: groupDisabled ? null : w.onPressed,
          style: h.TextButton.styleFrom(
            overlayColor: h.Colors.transparent,
            minimumSize: h.Size.square(t.targetSize),
            backgroundBuilder: buttonFeedback(
              t,
              a.ButtonVariant.ghost,
              borderWidth: w.variant == a.DisclosureVariant.bordered ? 1 : 0,
            ),
            backgroundColor: filled ? h.Color(p.background) : null,
            foregroundColor: h.Color(p.ink),
            padding: h.EdgeInsets.symmetric(
              horizontal: w.variant == a.DisclosureVariant.minimal ? 0 : 12,
              vertical: 8,
            ),
            shape: h.RoundedRectangleBorder(borderRadius: radius),
            side: w.variant == a.DisclosureVariant.bordered
                ? h.BorderSide(color: h.Color(p.muted))
                : null,
          ),
          child: h.Row(
            children: [
              h.Expanded(
                child: h.ExcludeFocus(
                  child: h.IgnorePointer(child: render(w.summary)),
                ),
              ),
              if (w.showChevron)
                h.ExcludeSemantics(
                  child: h.Text(
                    w.expanded ? t.icons.collapse : t.icons.expand,
                    style: h.TextStyle(
                      fontSize: t.icons.size,
                      color: h.Color(w.chevronInk(p)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  if (w is a.ControlGroup) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    return h.Semantics(
      identifier: w.id ?? scope?.identifier,
      container: true,
      explicitChildNodes: true,
      label: scope?.label?.text ?? w.label,
      hint: scope?.hint,
      enabled: groupDisabled ? false : null,
      validationResult: scope?.invalid == true
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      child: render(w.child),
    );
  }
  if (w is a.ArcaneRadioGroup) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final selected = w.selectedIndex;
    final focusIndex = selected != null && w.enabledAt(selected)
        ? selected
        : w.options.indexed
              .where((entry) => w.enabledAt(entry.$1))
              .firstOrNull
              ?.$1;
    final framed = w.variant != a.RadioGroupVariant.standard;
    final face = ChoiceFace.resolve(t, ChoiceKind.radio, w.size, w.color);
    h.Widget radioTile(int index) {
      final option = w.options[index];
      final enabled = !groupDisabled && w.enabledAt(index);
      final standard = !framed && face != null;
      final radio = h.RadioListTile<int>(
        overlayColor: noOverlay,
        value: index,
        focusNode: scope != null && index == focusIndex
            ? FieldTarget.of(context)
            : null,
        enabled: enabled,
        activeColor: face == null ? h.Color(w.ink(p)) : h.Colors.transparent,
        fillColor: face == null ? null : noOverlay,
        radioSide: face == null ? null : h.BorderSide.none,
        radioBackgroundColor: face == null ? null : noOverlay,
        minLeadingWidth: face?.slot,
        horizontalTitleGap: face?.gap,
        minTileHeight: standard
            ? face.radioHeight(enabled)
            : face == null
            ? null
            : 48,
        minVerticalPadding: standard ? face.radioPadding : null,
        titleAlignment: face == null ? null : h.ListTileTitleAlignment.center,
        radioScaleFactor: switch (w.size) {
          a.ComponentSize.sm => .875,
          a.ComponentSize.md => 1,
          a.ComponentSize.lg => 1.25,
        },
        title:
            face?.caption(context, option.label, enabled) ??
            h.Text(option.label),
        subtitle: option.description == null
            ? null
            : h.Padding(
                padding: h.EdgeInsets.only(
                  top: standard ? face.descriptionGap : 0,
                ),
                child:
                    face?.caption(
                      context,
                      option.description!,
                      enabled,
                      description: true,
                    ) ??
                    h.Text(option.description!),
              ),
        secondary: option.icon == null ? null : render(option.icon!),
        contentPadding: h.EdgeInsets.symmetric(
          horizontal: framed ? 10 : 0,
          vertical: w.variant == a.RadioGroupVariant.cards ? 6 : 0,
        ),
        shape: framed
            ? h.RoundedRectangleBorder(
                borderRadius: radius,
                side: h.BorderSide(
                  color: h.Color(index == selected ? p.ink : p.muted),
                ),
              )
            : null,
      );
      final tile = choiceSurface(radio);
      return FieldFeedback(
        key: h.ValueKey(option.value),
        theme: t,
        enabled: enabled,
        child:
            face?.decorate(
              tile,
              selected: selected == index,
              enabled: enabled,
              hasDescription: option.description != null,
              inset: framed ? 10 : 0,
            ) ??
            tile,
      );
    }

    final tiles = List<h.Widget>.generate(w.options.length, radioTile);
    final radio = h.RadioGroup<int>(
      groupValue: selected,
      onChanged: w.select,
      child: h.Column(
        crossAxisAlignment: h.CrossAxisAlignment.stretch,
        mainAxisSize: h.MainAxisSize.min,
        spacing: w.gap,
        children: [
          if (w.label != null) h.Text(w.required ? '${w.label} *' : w.label!),
          if (w.layout == a.RadioGroupLayout.vertical)
            ...tiles
          else
            h.LayoutBuilder(
              builder: (context, bounds) {
                final width = bounds.hasBoundedWidth
                    ? bounds.maxWidth
                    : h.MediaQuery.sizeOf(context).width;
                final limit = w.layout == a.RadioGroupLayout.grid
                    ? w.gridColumns
                    : tiles.length;
                final wanted = h.MediaQuery.textScalerOf(context).scale(150);
                final count = ((width + w.gap) / (wanted + w.gap))
                    .floor()
                    .clamp(1, limit < 1 ? 1 : limit);
                final tileWidth = (width - w.gap * (count - 1)) / count;
                return h.Wrap(
                  spacing: w.gap,
                  runSpacing: w.gap,
                  children: [
                    for (final tile in tiles)
                      h.SizedBox(width: tileWidth, child: tile),
                  ],
                );
              },
            ),
          if (w.helperText != null)
            h.Text(w.helperText!, style: h.TextStyle(color: h.Color(p.muted))),
          if (w.error != null)
            h.Semantics(liveRegion: true, child: h.Text(w.error!)),
        ],
      ),
    );
    if (w.id == null && scope == null) return radio;
    return h.Semantics(
      identifier: w.id ?? scope?.identifier,
      container: true,
      explicitChildNodes: true,
      label: scope?.label?.text ?? w.label,
      hint: scope?.hint,
      enabled: groupDisabled || w.disabled ? false : null,
      isRequired: w.required || scope?.label?.required == true ? true : null,
      validationResult: scope?.invalid == true || w.error != null
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      child: radio,
    );
  }
  if (w is a.ArcaneNavDropdown) {
    return NativeNavDropdown(
      menu: w,
      theme: t,
      render: render,
      disabled: groupDisabled,
      trigger: (button, node) =>
          _button(context, button, t, render, groupDisabled, focusNode: node),
    );
  }
  h.Widget renderButton(
    a.Button w, {
    h.FocusNode? focusNode,
    bool inactive = false,
    a.VoidCallback? overrideAction,
  }) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final action = groupDisabled || inactive
        ? null
        : overrideAction ?? w.action(c);
    final button = _button(
      context,
      w,
      t,
      render,
      groupDisabled || inactive,
      focusNode: focusNode ?? (scope == null ? null : FieldTarget.of(context)),
      action: action,
    );
    if (w.destination == null && w.id == null && scope == null) return button;
    return h.MergeSemantics(
      child: h.Semantics(
        identifier: w.id ?? scope?.identifier,
        label: scope?.label?.text,
        hint: scope?.hint,
        validationResult: scope?.invalid == true
            ? SemanticsValidationResult.invalid
            : SemanticsValidationResult.none,
        link: w.destination != null,
        child: button,
      ),
    );
  }

  if (w
      case DatePickerControl(:final trigger, :final panel, :final children) ||
          ComboboxControl(:final trigger, :final panel, :final children)) {
    final scope = a.ArcaneFieldScope.forControl(c, trigger);
    final disabled = groupDisabled || scope?.disabled == true;
    return h.Column(
      mainAxisSize: h.MainAxisSize.min,
      crossAxisAlignment: h.CrossAxisAlignment.stretch,
      children: [
        NativePicker(
          face: trigger.face!,
          panel: panel,
          footer: w is ComboboxControl ? w.footer : null,
          render: render,
          disabled: disabled,
          fieldFocus: scope == null ? null : FieldTarget.of(context),
          focusCalendar: _focusCalendarDay,
          button: (node) => renderButton(
            trigger,
            focusNode: node,
            inactive: disabled,
            overrideAction: panel.isOpen ? panel.onClose : null,
          ),
        ),
        for (final extra in children)
          if (extra != trigger && extra != panel) render(extra),
      ],
    );
  }
  NativeMenu renderMenu(
    a.ArcaneDropdownMenu menu, {
    bool disabled = false,
    h.Widget? fieldTrigger,
    h.FocusNode? fieldFocus,
  }) => NativeMenu(
    menu: menu,
    theme: t,
    render: render,
    disabled: groupDisabled || disabled,
    fieldTrigger: fieldTrigger,
    fieldFocus: fieldFocus,
    resolve: (item) => item.action(c),
    trigger: (button, node, inactive) =>
        renderButton(button, focusNode: node, inactive: inactive),
  );
  if (w is a.ArcaneDropdownMenu) return renderMenu(w);
  if (w is a.Button) return renderButton(w);
  if (w is a.SliderTrack) {
    final slider = w.slider;
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final theme = h.SliderTheme.of(context).copyWith(
      trackHeight: slider.thickness,
      tickMarkShape: slider.showSteps ? null : h.SliderTickMarkShape.noTickMark,
      rangeTickMarkShape: slider.showSteps
          ? null
          : const h.RoundRangeSliderTickMarkShape(tickMarkRadius: 0),
    );
    final color = h.Color(slider.color(p));
    if (slider.isRange) {
      return h.SliderTheme(
        data: theme,
        child: NativeRangeSlider(slider, scope, color, groupDisabled, theme: t),
      );
    }
    final face = MeterFace.slider(t, slider);
    final control = h.Slider(
      overlayColor: noOverlay,
      focusNode: scope == null ? null : FieldTarget.of(context),
      value: slider.effectiveValue,
      min: slider.min,
      max: slider.max,
      divisions: slider.divisions,
      activeColor: color,
      semanticFormatterCallback: (n) =>
          slider.ariaValueText ?? slider.format(n),
      onChanged: groupDisabled || slider.disabled || slider.onChanged == null
          ? null
          : slider.change,
    );
    return h.Semantics(
      identifier: slider.id ?? scope?.identifier,
      label: slider.ariaLabel ?? scope?.label?.text ?? slider.name,
      hint: scope?.hint,
      validationResult: scope?.invalid == true
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      child: h.SliderTheme(
        data: theme,
        child: face != null
            ? MeterSlider(face, control)
            : FieldFeedback(
                tracksDrag: true,
                theme: t,
                enabled:
                    !groupDisabled &&
                    !slider.disabled &&
                    slider.onChanged != null,
                child: control,
              ),
      ),
    );
  }
  if (w is a.ArcaneLoadingSpinner) {
    final paused = t.reducedMotion || h.MediaQuery.disableAnimationsOf(context);
    final face = MeterFace.resolve(t);
    if (face != null && w.color == null && w.size == null) {
      return MeterSpinner(face, w.label, paused);
    }
    final indicator = h.CircularProgressIndicator(
      value: paused ? .75 : null,
      strokeWidth: (w.diameter / 8).clamp(0.0, 3.0),
      strokeAlign: -1,
      color: h.Color(w.color?.value ?? p.progressInk(p.accent)),
      backgroundColor: h.Color(p.progressTrack),
    );
    return h.Semantics(
      label: w.label,
      liveRegion: true,
      excludeSemantics: true,
      child: h.Align(
        widthFactor: 1,
        heightFactor: 1,
        child: h.SizedBox.square(
          dimension: w.diameter,
          child: paused ? indicator : VisibleTickerMode(child: indicator),
        ),
      ),
    );
  }
  if (w is a.ArcaneKbd) {
    final face = LabelFace.keycap(t, w);
    if (face != null) return themedShortcut(w, face);
    final outlined = w.variant != a.KbdStyle.flat;
    final style = h.TextStyle(
      fontFamily: 'monospace',
      color: h.Color(p.ink),
      fontSize: w.fontSize,
    );
    return h.Semantics(
      label: w.label,
      excludeSemantics: true,
      child: h.Wrap(
        spacing: 5,
        runSpacing: 6,
        crossAxisAlignment: h.WrapCrossAlignment.center,
        children: [
          for (final (i, key) in w.parts.indexed) ...[
            if (i > 0 && w.separator.isNotEmpty)
              h.Text(w.separator, style: style),
            h.Container(
              padding: const h.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: h.BoxDecoration(
                color: w.variant == a.KbdStyle.outline
                    ? null
                    : h.Color(p.background),
                border: outlined ? h.Border.all(color: h.Color(p.muted)) : null,
                borderRadius: h.BorderRadius.circular(t.radius.clamp(0.0, 5.0)),
                boxShadow: w.variant == a.KbdStyle.raised
                    ? [
                        h.BoxShadow(
                          color: h.Color(p.muted),
                          offset: const h.Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: h.Text(key, style: style),
            ),
          ],
        ],
      ),
    );
  }
  if (w is MeterBar) return meterBar(w);
  if (w is a.ArcaneCircularProgress) {
    final face = MeterFace.resolve(t);
    if (face != null && w.fillColor == null && w.trackColor == null) {
      return meterCircle(w, face);
    }
    final diameter = w.size;
    return h.Semantics(
      label: w.label ?? 'Progress',
      value: w.percentage,
      excludeSemantics: true,
      child: h.Center(
        child: h.SizedBox.square(
          dimension: diameter,
          child: h.Stack(
            fit: h.StackFit.expand,
            children: [
              h.CircularProgressIndicator(
                value: w.amount,
                strokeWidth: w.strokeWidth,
                strokeAlign: -1,
                color: h.Color(w.fillColor?.value ?? p.progressInk(p.accent)),
                backgroundColor: h.Color(
                  w.trackColor?.value ?? p.progressTrack,
                ),
              ),
              if (w.showPercentage)
                h.Padding(
                  padding: h.EdgeInsets.all(w.strokeWidth + 2),
                  child: h.FittedBox(
                    fit: h.BoxFit.scaleDown,
                    child: h.Text(w.percentage),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  if (w is a.ProgressBar) {
    final paused =
        w.indeterminate &&
        (t.reducedMotion || h.MediaQuery.disableAnimationsOf(context));
    final bar = h.LinearProgressIndicator(
      value: paused
          ? .4
          : w.indeterminate
          ? null
          : w.value,
      color: h.Color(w.indicatorColor ?? p.progressInk(p.accent)),
      backgroundColor: h.Color(w.trackColor ?? p.progressTrack),
      minHeight: w.height,
      semanticsLabel: w.label,
    );
    return paused
        ? h.Semantics(
            label: w.label,
            value: 'In progress',
            excludeSemantics: true,
            child: bar,
          )
        : w.indeterminate
        ? VisibleTickerMode(child: bar)
        : bar;
  }
  if (w is a.OtpSlots) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    return fieldSemantics(
      scope,
      NativeOtpSlots(w, t, scope, groupDisabled),
      required: false,
      error: w.config.error,
      hasLabel: true,
      identifier: null,
    );
  }
  if (w is a.TextInput) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    return fieldSemantics(
      scope,
      _Input(
        w,
        render,
        t,
        groupDisabled,
        scope == null ? null : FieldTarget.of(context),
      ),
      identifier: w.id,
      required: w.required,
      error: w.error,
      hasLabel: w.label != null,
    );
  }
  if (w is a.Checkbox) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final change = groupDisabled || scope?.disabled == true
        ? null
        : w.onChanged;
    final face = ChoiceFace.resolve(
      t,
      w is a.ToggleSwitch ? ChoiceKind.toggle : ChoiceKind.checkbox,
      w.size,
      w.color,
    );
    final color = w.color.ink(p);
    final active = h.Color(color);
    final mark = h.Color(
      a.contrastRatio(color, 0xffffffff) >= 4.5 ? 0xffffffff : 0xff000000,
    );
    final padding = face != null && w is! a.ToggleSwitch
        ? context
                  .dependOnInheritedWidgetOfExactType<CheckboxInsets>()
                  ?.padding ??
              h.EdgeInsets.zero
        : h.EdgeInsets.zero;
    final title = w.label.isEmpty
        ? null
        : face?.caption(
                context,
                w.label,
                change != null,
                semanticsLabel: w.ariaLabel,
              ) ??
              h.Text(w.label, semanticsLabel: w.ariaLabel);
    final subtitle = w.description == null
        ? null
        : face?.caption(
                context,
                w.description!,
                change != null,
                description: true,
              ) ??
              h.Text(w.description!);
    final compact = title == null && subtitle == null;
    final dense = w.size == a.ComponentSize.sm;
    final h.Widget control;
    if (w is a.ToggleSwitch) {
      control = compact
          ? h.Switch(
              overlayColor: noOverlay,
              value: w.value,
              onChanged: change,
              activeTrackColor: active,
              activeThumbColor: mark,
            )
          : h.SwitchListTile(
              overlayColor: noOverlay,
              contentPadding: face == null ? null : h.EdgeInsets.zero,
              thumbColor: face == null ? null : noOverlay,
              trackColor: face == null ? null : noOverlay,
              trackOutlineColor: face == null ? null : noOverlay,
              minLeadingWidth: face?.slot,
              horizontalTitleGap: w.labelLeft ? face?.trailingGap : face?.gap,
              minTileHeight: face?.toggleHeight,
              minVerticalPadding: face == null ? null : 0,
              value: w.value,
              title: title,
              dense: dense,
              visualDensity: w.size == a.ComponentSize.lg
                  ? const h.VisualDensity(vertical: 2)
                  : null,
              activeTrackColor: face == null ? active : null,
              activeThumbColor: face == null ? mark : null,
              controlAffinity: w.labelLeft
                  ? h.ListTileControlAffinity.trailing
                  : h.ListTileControlAffinity.leading,
              onChanged: change,
            );
    } else {
      final h.ValueChanged<bool?>? toggle = change == null
          ? null
          : (v) => change(v ?? false);
      control = compact
          ? h.Transform.scale(
              scale: w.indicatorSize / 20,
              child: h.Checkbox(
                overlayColor: noOverlay,
                value: w.value,
                activeColor: active,
                checkColor: mark,
                onChanged: toggle,
              ),
            )
          : h.CheckboxListTile(
              overlayColor: noOverlay,
              contentPadding: face == null ? null : padding,
              fillColor: face == null ? null : noOverlay,
              side: face == null ? null : h.BorderSide.none,
              minLeadingWidth: face?.slot,
              horizontalTitleGap: face?.gap,
              // Desktop density otherwise subtracts another 4px from the
              // stylesheet's gap between the indicator and its caption.
              visualDensity: face == null ? null : h.VisualDensity.standard,
              minTileHeight: face?.checkboxHeight(change != null, padding),
              minVerticalPadding: face == null ? null : 0,
              titleAlignment: face == null
                  ? null
                  : h.ListTileTitleAlignment.center,
              value: w.value,
              title: title,
              subtitle: subtitle == null || face == null
                  ? subtitle
                  : h.Padding(
                      padding: h.EdgeInsets.only(
                        top: face.checkboxDescriptionGap,
                      ),
                      child: subtitle,
                    ),
              dense: dense,
              activeColor: face == null ? active : h.Colors.transparent,
              checkColor: face == null ? mark : h.Colors.transparent,
              checkboxScaleFactor: w.indicatorSize / 20,
              controlAffinity: h.ListTileControlAffinity.leading,
              onChanged: toggle,
            );
    }
    final child = compact ? control : choiceSurface(control);
    return fieldSemantics(
      scope,
      h.Semantics(
        label: title == null ? w.ariaLabel : null,
        child: FieldFeedback(
          theme: t,
          enabled: change != null,
          focusOnly: face?.liftOnHover ?? false,
          child:
              face?.decorate(
                child,
                selected: w.value,
                enabled: change != null,
                compact: compact,
                hasDescription: subtitle != null,
                padding: padding,
                trailing: w is a.ToggleSwitch && w.labelLeft,
              ) ??
              child,
        ),
      ),
      identifier: w.id,
      required: false,
      error: null,
      invalid: w is a.ToggleSwitch && w.invalid,
      hasLabel: title != null || w.ariaLabel != null,
    );
  }

  if (w is a.Slider) {
    return h.Semantics(
      label: w.label,
      child: FieldFeedback(
        tracksDrag: true,
        theme: t,
        enabled: !groupDisabled && w.onChanged != null,
        child: h.Slider(
          overlayColor: noOverlay,
          min: w.min,
          max: w.max,
          value: w.value,
          onChanged: groupDisabled ? null : w.onChanged,
        ),
      ),
    );
  }
  if (w is a.ArcaneSelect) {
    final controls = t.controls;
    // An accessibility label names the menu without adding another line
    // above fields that already have a surrounding caption.
    final scenePicker = w is a.AsciiSceneSelect;
    // At large type, keep the scene name between the step buttons. The
    // open menu and the accessible value retain the full numbered label.
    final largeScene =
        scenePicker &&
        w.size == a.ComponentSize.sm &&
        h.MediaQuery.textScalerOf(context).scale(16) >= 24;
    final label = w.label;
    final title = w.required && label != null ? '$label *' : label;
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final enabled = !groupDisabled && w.enabled && scope?.disabled != true;
    final face = t.fieldFace(
      w.size.buttonSize,
      select: true,
      scenePicker: scenePicker,
      labelMetrics: w.labelMetrics,
    );
    final selected = w.options
        .where((item) => item.value == w.value)
        .firstOrNull;
    final value = selected?.label ?? w.placeholder ?? '';
    final menuLabel =
        w.ariaLabel ??
        label ??
        scope?.label?.text ??
        w.placeholder ??
        'Options';
    final control = renderMenu(
      a.ArcaneDropdownMenu(
        trigger: w,
        triggerLabel: label == null ? w.ariaLabel : null,
        triggerDescription: value,
        menuLabel: menuLabel,
        items: [
          for (final item in w.options)
            a.MenuItemRadio(
              group: w.id ?? menuLabel,
              label: item.label,
              value: item.value,
              selected: item == selected,
              disabled: item.disabled,
              onChanged: w.select,
            ),
        ],
      ),
      disabled: !enabled,
      fieldFocus: scope == null ? null : FieldTarget.of(context),
      fieldTrigger: h.ConstrainedBox(
        constraints: h.BoxConstraints(
          minHeight:
              face?.height ??
              (controls != null
                  ? 24
                  : w.size == a.ComponentSize.lg
                  ? 56
                  : 48),
        ),
        child: h.Padding(
          padding: face?.padding ?? h.EdgeInsets.zero,
          child: h.Row(
            children: [
              h.Expanded(
                child: h.Text(
                  largeScene
                      ? value.replaceFirst(RegExp(r'^\d+  '), '')
                      : value,
                  maxLines: 1,
                  overflow: h.TextOverflow.ellipsis,
                  style:
                      (face?.textStyle ??
                              h.Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontSize: controls?.fontSize))
                          ?.copyWith(
                            color: selected == null
                                ? h.Color(face?.hint ?? p.muted)
                                : null,
                          ),
                ),
              ),
              face?.selectIcon ??
                  h.Icon(h.Icons.arrow_drop_down, color: h.Color(p.muted)),
            ],
          ),
        ),
      ),
    );
    return fieldSemantics(
      scope,
      face == null
          ? FieldFeedback(
              enabled: enabled,
              theme: t,
              child: h.InputDecorator(
                decoration: h.InputDecoration(
                  border: h.OutlineInputBorder(borderRadius: radius),
                  isDense: w.size == a.ComponentSize.sm,
                  constraints: controls == null
                      ? null
                      : h.BoxConstraints(
                          minHeight: t.controlHeight(w.size.buttonSize),
                        ),
                  contentPadding: controls == null
                      ? null
                      : h.EdgeInsets.symmetric(
                          horizontal: controls.paddingX,
                          vertical: 6,
                        ),
                  labelText: title,
                  errorText: w.error,
                ),
                isEmpty: w.selection == null && w.placeholder == null,
                child: control,
              ),
            )
          : StyledField(
              face: face,
              enabled: enabled,
              label: title,
              invalid: w.invalid || scope?.invalid == true,
              error: w.error,
              child: control,
            ),
      identifier: w.id,
      required: w.required,
      error: w.error,
      invalid: w.invalid,
      hasLabel: label != null || w.ariaLabel != null,
    );
  }
  if (w is a.DatePicker) {
    return h.OutlinedButton(
      onPressed: groupDisabled
          ? null
          : () async {
              final date = await h.showDatePicker(
                context: context,
                initialDate: w.value,
                firstDate: DateTime(1),
                lastDate: DateTime(9999, 12, 31),
              );
              if (date != null && context.mounted) w.onChanged(date);
            },
      child: h.Text(
        '${w.label}  ${w.value.toIso8601String().split("T").first}',
      ),
    );
  }
  if (w is a.Tooltip) {
    return h.Tooltip(message: w.message, child: render(w.child));
  }
  if (w is a.Panel) {
    h.Widget content = render(w.content);
    if (w.isOpen) {
      // Modal entries are siblings of the page. Carry the nearest instance
      // of each shared dependency into the entry and follow later changes.
      final seen = <Type>{};
      context.visitAncestorElements((element) {
        final scope = element.widget;
        if (scope is _Scope && seen.add(scope.value.runtimeType)) {
          context.dependOnInheritedElement(element as h.InheritedElement);
          content = _Scope(scope.value, child: content);
        }
        return element.widget is! h.Overlay;
      });
      content = FieldSetState(disabled: groupDisabled, child: content);
    }
    return NativePanel(w, content, w.entrance(t));
  }
  if (w is a.AsciiText) {
    final motion = a.AsciiMotionScope.of(c);
    final animate =
        w.animated &&
        motion.enabled &&
        !h.MediaQuery.disableAnimationsOf(context);
    return NativeDecode(
      w.text,
      h.Color(p.ink),
      animate ? motion.intensity : 0,
      style: w.style == null ? null : _textStyle(w.style!),
      key: h.ValueKey((w.text, animate)),
    );
  }
  if (w is EmptyIllustration) return emptyIllustration(w, t);
  if (w is a.AsciiArt) return NativeArt(w, t);
  if (w is a.AsciiFrame) {
    return NativeFrame(w, t, a.AsciiMotionScope.of(c), render(w.child));
  }
  if (w is a.AsciiSignal) {
    return NativeSignal(w, a.AsciiMotionScope.of(c), render);
  }
  if (w is a.AsciiField) {
    return NativeScene(
      w,
      a.AsciiMotionScope.of(c),
      child: w.child == null ? null : render(w.child!),
    );
  }
  throw UnsupportedError('Missing Flutter renderer for ${w.runtimeType}');
}

class _Input extends h.StatefulWidget {
  final a.TextInput config;
  final h.Widget Function(a.Widget) render;
  final bool disabled;
  final a.ArcaneTheme theme;
  final h.FocusNode? focusNode;
  const _Input(
    this.config,
    this.render,
    this.theme,
    this.disabled,
    this.focusNode,
  );
  @override
  h.State<_Input> createState() => _InputState();
}

class _InputState extends h.State<_Input> {
  final localFocus = h.FocusNode();
  late final controller = h.TextEditingController(text: widget.config.value);
  // An overlay may receive the parent response to an edit one frame later.
  // Remember just the last unacknowledged draft, coalescing IME events.
  String? previousDraft;
  bool editing = false;

  void change(String text) {
    if (!editing && widget.config.value != null) {
      editing = true;
      h.WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        editing = false;
        previousDraft = controller.text == widget.config.value
            ? null
            : controller.text;
        if (previousDraft != null) {
          // A later, intentional reset to this text must still take effect.
          h.WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !editing) previousDraft = null;
          });
        }
      });
    }
    widget.config.onChanged?.call(text);
  }

  @override
  void didUpdateWidget(_Input oldWidget) {
    super.didUpdateWidget(oldWidget);
    final text = widget.config.value;
    if (text == oldWidget.config.value) return;
    final olderEdit = editing && previousDraft != null && text == previousDraft;
    previousDraft = null;
    if (!olderEdit && text != controller.text) {
      controller.value = h.TextEditingValue(
        text: text ?? '',
        selection: h.TextSelection.collapsed(offset: text?.length ?? 0),
      );
    }
  }

  @override
  void dispose() {
    localFocus.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  h.Widget build(h.BuildContext context) {
    final w = widget.config;
    final controls = widget.theme.controls;
    final face = w.borderless || w is a.OtpField
        ? null
        : widget.theme.fieldFace(
            w.size.buttonSize,
            multiline: w is a.TextArea,
            labelMetrics: w.labelMetrics,
          );
    final enabled = !w.disabled && !widget.disabled;
    final node = widget.focusNode ?? localFocus;
    final editor = h.TextField(
      textAlignVertical: w.borderless || face != null && !face.multiline
          ? h.TextAlignVertical.center
          : null,
      controller: controller,
      focusNode: face == null ? widget.focusNode : node,
      autofocus: w.autofocus,
      autofillHints: w is a.OtpField
          ? const [h.AutofillHints.oneTimeCode]
          : null,
      inputFormatters: w is a.OtpField
          ? [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(w.length),
            ]
          : null,
      style:
          face?.textStyle ??
          (controls == null && w is! a.OtpField
              ? null
              : h.TextStyle(
                  fontSize: controls?.fontSize,
                  letterSpacing: w is a.OtpField ? 4 : null,
                )),
      keyboardType: w is a.OtpField
          ? h.TextInputType.number
          : w is a.TextArea
          ? h.TextInputType.multiline
          : switch (w.type) {
              a.TextInputType.email => h.TextInputType.emailAddress,
              a.TextInputType.password => h.TextInputType.visiblePassword,
              a.TextInputType.tel => h.TextInputType.phone,
              a.TextInputType.url => h.TextInputType.url,
              a.TextInputType.number => const h.TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              _ => h.TextInputType.text,
            },
      textInputAction: w.type == a.TextInputType.search
          ? h.TextInputAction.search
          : null,
      obscureText: w.type == a.TextInputType.password,
      autocorrect: w.type == a.TextInputType.text,
      enableSuggestions: w is! a.OtpField && w.type != a.TextInputType.password,
      minLines: w is a.TextArea ? w.rows : null,
      maxLines: w is a.TextArea ? w.rows : 1,
      enabled: enabled,
      readOnly: w.readOnly,
      onChanged: w.onChanged == null ? null : change,
      onSubmitted: w.onSubmitted,
      decoration:
          face?.decoration(w, widget.render) ??
          h.InputDecoration(
            prefixIcon: w.prefix == null ? null : widget.render(w.prefix!),
            suffixIcon: w.suffix == null ? null : widget.render(w.suffix!),
            isDense: w.borderless || w.size == a.ComponentSize.sm,
            prefixIconConstraints: w.borderless
                ? const h.BoxConstraints()
                : null,
            constraints: w.borderless || controls == null
                ? null
                : h.BoxConstraints(
                    minHeight: widget.theme.controlHeight(w.size.buttonSize),
                  ),
            contentPadding: w.borderless
                ? h.EdgeInsets.zero
                : controls != null
                ? h.EdgeInsets.symmetric(
                    horizontal: controls.paddingX,
                    vertical: 6,
                  )
                : w.size == a.ComponentSize.lg
                ? const h.EdgeInsets.all(20)
                : null,
            labelText: w.label,
            hintText: w.placeholder,
            helperText: w.helperText,
            errorText: w.error,
            border: w.borderless
                ? h.InputBorder.none
                : controls == null
                ? const h.OutlineInputBorder()
                : h.OutlineInputBorder(
                    borderRadius: h.BorderRadius.circular(widget.theme.radius),
                  ),
            focusedBorder: h.OutlineInputBorder(
              borderRadius: h.BorderRadius.circular(widget.theme.radius),
              borderSide: h.BorderSide(
                color: h.Color(widget.theme.colors.focusRing),
                width: 2,
              ),
            ),
          ),
    );
    final field = h.Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focus) => focus ? w.onFocus?.call() : w.onBlur?.call(),
      child: face == null
          ? FieldFeedback(
              theme: widget.theme,
              enabled: enabled,
              focused: false,
              child: editor,
            )
          : StyledField(
              face: face,
              enabled: enabled,
              label: w.label,
              focusLabel: node.requestFocus,
              helper: w.helperText,
              error: w.error,
              child: editor,
            ),
    );
    if (w is! a.TextArea) return field;
    // Let a finite width cap take effect even inside a stretched column.
    // Keep the editable subtree mounted when the constraints change.
    return h.Align(
      alignment: h.AlignmentDirectional.topStart,
      widthFactor: 1,
      heightFactor: 1,
      child: h.ConstrainedBox(
        constraints: h.BoxConstraints(
          minWidth: w.minWidth ?? 0,
          maxWidth: w.maxWidth ?? double.infinity,
          minHeight: w.minHeight ?? 0,
          maxHeight: w.maxHeight ?? double.infinity,
        ),
        child: field,
      ),
    );
  }
}

a.SlotRegistry<h.Widget> nativeSlots() => a.SlotRegistry<h.Widget>();

/// Match the browser's initial target, skipping navigation controls and
/// disabled days. Ranges focus the first selected day in the displayed month.
void _focusCalendarDay(h.FocusScopeNode scope) {
  h.FocusNode? first;
  for (final target in scope.traversalDescendants) {
    final item = target.context?.findAncestorWidgetOfExactType<_Node>()?.node;
    if (item is! CalendarButton || !item.day) continue;
    if (item.active) {
      target.requestFocus();
      return;
    }
    first ??= target;
  }
  first?.requestFocus();
}

h.Widget _button(
  h.BuildContext context,
  a.Button w,
  a.ArcaneTheme t,
  h.Widget Function(a.Widget) render,
  bool groupDisabled, {
  h.FocusNode? focusNode,
  a.VoidCallback? action,
}) {
  final face = w.label != null && !w.truncate && w.icon == null && !w.loading
      ? t.buttonFace(
          w.variant,
          w.size,
          asciiAction: w is a.AsciiButton ? w.appearance : null,
          compactMotion: w is a.MinimalismButton && w.fullWidth,
          familyTab: w is a.MinimalismButton && w.familyTab,
        )
      : null;
  final press = !groupDisabled && w.enabled ? action ?? w.onPressed : null;
  if (w is a.ChoiceTrigger && w.face != null) {
    return pickerTrigger(w, w.face!, focusNode, press);
  }
  if (w is SidebarButton) {
    return styledSidebarButton(
      w,
      t,
      render,
      focusNode,
      press,
      h.MediaQuery.sizeOf(context).width,
    );
  }
  final faceButton = w is a.PageButton && w.face != null
      ? styledPageButton(w, t, render, focusNode, press)
      : w is CalendarButton
      ? styledCalendarButton(w, t, focusNode, press)
      : w is ToggleFace
      ? styledToggle(w, t, render, focusNode, press)
      : face == null
      ? _defaultButton(context, w, t, render, focusNode, press)
      : styledButton(context, w, t, face, focusNode, press);
  final button = w.child == null
      ? faceButton
      : ActionContent(child: faceButton);
  final control = w is a.ChoiceTrigger
      ? h.MergeSemantics(
          child: h.Semantics(expanded: w.expanded, child: button),
        )
      : w is a.PageButton && w.current
      ? h.Semantics(selected: true, child: button)
      : w.pressed == null
      ? button
      : h.MergeSemantics(
          child: h.Semantics(toggled: w.pressed, child: button),
        );
  return w.fullWidth
      ? h.SizedBox(width: double.infinity, child: control)
      : control;
}

h.Widget _defaultButton(
  h.BuildContext context,
  a.Button w,
  a.ArcaneTheme t,
  h.Widget Function(a.Widget) render,
  h.FocusNode? focusNode,
  a.VoidCallback? action,
) {
  final radius = h.BorderRadius.circular(t.radius);
  final p = t.colors;

  final v = w.variant;
  final terminal =
      t.surfaceStyle == a.SurfaceStyle.terminal &&
      p.roles != null &&
      w.icon == null &&
      w.label != null &&
      !w.loading &&
      w.size == a.ButtonSize.md &&
      !w.truncate &&
      const {
        a.ButtonVariant.primary,
        a.ButtonVariant.secondary,
        a.ButtonVariant.outline,
      }.contains(v);
  final primary = v == a.ButtonVariant.primary;
  final outline = v == a.ButtonVariant.outline;
  final side = terminal && v != a.ButtonVariant.secondary
      ? h.BorderSide(
          color: h.Color(primary ? p.accent : p.roles!.secondaryForeground),
        )
      : t.surfaceStyle == a.SurfaceStyle.bold ||
            t.surfaceStyle == a.SurfaceStyle.classic
      ? h.BorderSide(color: h.Color(p.ink), width: t.borderWidth)
      : outline
      ? h.BorderSide(color: h.Color(p.muted))
      : null;
  final height = terminal ? (primary ? 52.0 : 44.0) : t.controlHeight(w.size);
  final reduced = t.reducedMotion || h.MediaQuery.disableAnimationsOf(context);
  final timings = t.transitions;
  final icon = w.loading ? null : w.icon;
  final label = h.Text(
    w.loading ? 'Loading…' : w.label ?? '',
    semanticsLabel: w.accessibleName,
    style: v == a.ButtonVariant.link
        ? const h.TextStyle(decoration: h.TextDecoration.underline)
        : null,
    maxLines: w.truncate ? 1 : null,
    overflow: w.truncate ? h.TextOverflow.ellipsis : null,
  );
  return ControlPress(
    theme: t,
    builder: (states) => h.FilledButton(
      statesController: states,
      focusNode: focusNode,
      onPressed: action,
      style: h.FilledButton.styleFrom(
        splashFactory: h.NoSplash.splashFactory,
        overlayColor: h.Colors.transparent,
        elevation: 0,
        minimumSize: h.Size(t.targetSize, height),
        textStyle: terminal
            ? h.TextStyle(
                fontFamily: t.font,
                fontSize: 16,
                height: 1.35,
                fontWeight: h.FontWeight.w600,
              )
            : t.controls == null
            ? null
            : h.Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontSize: t.controls!.fontSize),
        foregroundBuilder: terminal
            ? (context, states, child) {
                final disabled = states.contains(h.WidgetState.disabled);
                final pressed =
                    !disabled && states.contains(h.WidgetState.pressed);
                final hover =
                    !disabled && states.contains(h.WidgetState.hovered);
                final ink = h.Color(
                  disabled
                      ? p.muted
                      : pressed
                      ? p.roles!.success
                      : hover
                      ? p.roles!.secondaryForeground
                      : v == a.ButtonVariant.secondary
                      ? p.ink
                      : p.accent,
                );
                h.Widget symbol(String glyph) => h.ExcludeSemantics(
                  child: h.Text(
                    glyph,
                    style: h.TextStyle(
                      color: !primary && !disabled
                          ? h.Color(p.roles!.secondaryForeground)
                          : ink,
                    ),
                  ),
                );
                return h.DefaultTextStyle.merge(
                  style: h.TextStyle(color: ink),
                  child: h.Row(
                    mainAxisSize: h.MainAxisSize.min,
                    spacing: 6.75,
                    children: [
                      if (v == a.ButtonVariant.secondary) symbol('['),
                      h.Flexible(child: child!),
                      if (v == a.ButtonVariant.secondary) symbol(']'),
                      if (primary)
                        symbol(
                          disabled
                              ? '×'
                              : pressed
                              ? '✓'
                              : hover
                              ? '»'
                              : '→',
                        ),
                    ],
                  ),
                );
              }
            : t.motion == null ||
                  reduced ||
                  t.surfaceStyle != a.SurfaceStyle.outlined ||
                  t.name.toLowerCase().contains('shadcn')
            ? null
            : (context, states, child) {
                final pressed = states.contains(h.WidgetState.pressed);
                final timing = pressed ? timings.fast : timings.base;
                return h.AnimatedScale(
                  scale: pressed ? .98 : 1,
                  duration: timing.duration,
                  curve: motionCurve(timing.easing),
                  child: child,
                );
              },
        padding: h.EdgeInsets.symmetric(
          horizontal: terminal
              ? (primary ? 23.1 : 10.4)
              : t.controls?.paddingX ?? (w.size == a.ButtonSize.sm ? 10 : 16),
        ),
        shape: h.RoundedRectangleBorder(borderRadius: radius),
        side: side,
        backgroundBuilder: buttonFeedback(
          t,
          v,
          borderWidth: side?.width ?? 0,
          fill: terminal ? h.Colors.transparent : null,
          outerEffect: true,
        ),
        backgroundColor:
            terminal || v == a.ButtonVariant.ghost || v == a.ButtonVariant.link
            ? h.Colors.transparent
            : h.Color(p.fill(v)),
        foregroundColor: h.Color(p.foreground(v)),
        animationDuration: h.MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : t.motionDuration,
      ),
      child: icon == null
          ? w.child != null && !w.loading && w.label == null
                ? render(w.child!)
                : label
          : w.label == null
          ? h.Semantics(label: w.accessibleName, child: render(icon))
          : h.Row(
              mainAxisSize: h.MainAxisSize.min,
              spacing: 8,
              children: [
                if (w.iconPosition == a.ButtonIconPosition.leading)
                  render(icon),
                h.Flexible(child: label),
                if (w.iconPosition == a.ButtonIconPosition.trailing)
                  render(icon),
              ],
            ),
    ),
  );
}

h.Widget _grid(
  List<a.Widget> children,
  double gap,
  int Function(double) columns,
  h.Widget Function(a.Widget) render,
) => h.LayoutBuilder(
  builder: (context, b) {
    final available = b.hasBoundedWidth
        ? b.maxWidth
        : h.MediaQuery.sizeOf(context).width;
    final count = columns(available);
    final width = ((available - gap * (count - 1)) / count).clamp(
      0.0,
      available,
    );
    return h.Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final item in children)
          h.SizedBox(
            key: item.key == null ? null : h.ValueKey(item.key),
            width: width,
            child: render(item),
          ),
      ],
    );
  },
);
