import 'package:arcane_ui_platform/arcane_ui_platform.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:meta/meta.dart';

typedef VoidCallback = void Function();
typedef AsyncCallback = Future<void> Function();
typedef ValueChanged<T> = void Function(T value);
typedef ValueGetter<T> = T Function();
typedef ValueSetter<T> = void Function(T value);
typedef WidgetBuilder = Widget Function(BuildContext);
typedef IndexedWidgetBuilder = Widget Function(BuildContext, int);

/// A null result marks the end of the source. Counted lists still require a
/// non-null widget for every index below their declared item count.
typedef NullableIndexedWidgetBuilder = Widget? Function(BuildContext, int);
typedef ErrorBuilder = Widget Function(Object, StackTrace);

abstract class Key {
  const Key.empty();
  const factory Key(String value) = ValueKey<String>;
}

class ValueKey<T> extends Key {
  final T value;
  const ValueKey(this.value) : super.empty();
  @override
  bool operator ==(Object other) =>
      other is ValueKey<T> &&
      other.runtimeType == runtimeType &&
      value == other.value;
  @override
  int get hashCode => Object.hash(runtimeType, value);
}

class UniqueKey extends Key {
  UniqueKey() : super.empty();
}

@immutable
abstract class Widget {
  final Key? key;
  const Widget({this.key});
}

abstract class StatelessWidget extends Widget {
  const StatelessWidget({super.key});
  Widget build(BuildContext context);
}

class Builder extends StatelessWidget {
  final WidgetBuilder builder;
  const Builder({required this.builder, super.key});
  @override
  Widget build(BuildContext context) => builder(context);
}

abstract class StatefulWidget extends Widget {
  const StatefulWidget({super.key});
  State<StatefulWidget> createState();
}

abstract class InheritedWidget extends Widget {
  final Widget child;
  const InheritedWidget({required this.child, super.key});
  bool updateShouldNotify(covariant InheritedWidget oldWidget);
}

/// Resolves user preferences once for a subtree before either host renders it.
class ArcaneThemeProvider extends StatelessWidget {
  final ArcaneTheme theme;
  final Brightness brightness;
  final bool highContrast, reduceMotion;
  final Widget child;

  const ArcaneThemeProvider({
    required this.theme,
    this.brightness = Brightness.dark,
    this.highContrast = false,
    this.reduceMotion = false,
    required this.child,
    super.key,
  });

  static ArcaneThemeProvider? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Theme>()?._provider;

  @override
  Widget build(BuildContext context) => Theme._resolve(this);
}

class Theme extends InheritedWidget {
  final ArcaneTheme data;
  final ArcaneThemeProvider? _provider;

  const Theme({required this.data, required super.child, super.key})
    : _provider = null;

  Theme._resolve(ArcaneThemeProvider provider)
    : _provider = provider,
      data = provider.theme.preferences(
        dark: provider.brightness == Brightness.dark,
        highContrast: provider.highContrast,
        reduceMotion: provider.reduceMotion,
      ),
      super(child: provider.child);

  @override
  bool updateShouldNotify(Theme oldWidget) =>
      oldWidget.data != data || oldWidget._provider != _provider;
}

extension ArcaneThemeContext on BuildContext {
  /// The requested brightness stays available even when high contrast
  /// substitutes its own palette. A plain Theme follows its actual surface.
  Brightness get brightness {
    final scope = dependOnInheritedWidgetOfExactType<Theme>();
    if (scope == null) return Brightness.dark;
    return scope._provider?.brightness ??
        (PaletteGenerator.relativeLuminance(scope.data.colors.surface) < .4
            ? Brightness.dark
            : Brightness.light);
  }

  bool get isDark => brightness == Brightness.dark;
  bool get isLight => brightness == Brightness.light;
  String get brightnessClass => brightness.name;
}

class ErrorBoundary extends InheritedWidget {
  final ErrorBuilder fallback;
  const ErrorBoundary({
    required this.fallback,
    required super.child,
    super.key,
  });
  @override
  bool updateShouldNotify(ErrorBoundary oldWidget) =>
      oldWidget.fallback != fallback;
}

/// Each adapter stores the nearest value of each type in a host inherited model.
typedef Dependencies = Map<Type, InheritedWidget>;

/// Host preferences are independent of any overrides in the widget tree.
typedef SystemAppearance = ({
  Brightness brightness,
  bool highContrast,
  bool reduceMotion,
});

/// The server and the first browser frame agree before media queries run.
const defaultAppearance = (
  brightness: Brightness.light,
  highContrast: false,
  reduceMotion: false,
);

class BuildContext {
  final SystemAppearance Function()? _readAppearance;

  /// Only widgets reading this getter subscribe to appearance changes.
  SystemAppearance get systemAppearance =>
      _readAppearance?.call() ?? defaultAppearance;

  final InheritedWidget? Function(Type) _depend;
  final PlatformServices services;
  final bool isServer;
  final Future<bool> Function(String title, String message) confirm;
  final void Function(String message) notify;

  /// Scroll the nearest enclosing viewport to this mounted element.
  final VoidCallback? reveal;
  const BuildContext(
    this._depend, {
    this.isServer = false,
    this.reveal,
    required this.services,
    required this.confirm,
    required this.notify,
    this._readAppearance,
  });
  T? dependOnInheritedWidgetOfExactType<T extends InheritedWidget>() =>
      _depend(T) as T?;
  ArcaneTheme get theme =>
      dependOnInheritedWidgetOfExactType<Theme>()?.data ?? ArcaneTheme.shadcn;
  Widget guard(Widget Function() build) {
    try {
      return build();
    } catch (e, s) {
      final boundary = dependOnInheritedWidgetOfExactType<ErrorBoundary>();
      if (boundary == null) rethrow;
      return boundary.fallback(e, s);
    }
  }
}

abstract class State<T extends StatefulWidget> {
  StateBinding? _binding;
  bool get mounted => _binding != null;
  StateBinding get _owner =>
      _binding ?? (throw StateError('State is unmounted'));
  T get widget => _owner.widget as T;
  BuildContext get context => _owner.context;
  void initState() {}
  void didUpdateWidget(covariant T oldWidget) {}
  void didChangeDependencies() {}
  void dispose() {}
  void setState(VoidCallback change) => _owner._invalidate(change);

  /// Suppress updates when an outstanding operation finishes after disposal.
  Future<void> updateAsync<V>(Future<V> future, ValueChanged<V> apply) async {
    final value = await future;
    if (mounted) setState(() => apply(value));
  }

  Widget build(BuildContext context);
}

/// One per host state. The host retains all responsibility for scheduling.
final class StateBinding {
  StatefulWidget _widget;
  StatefulWidget get widget => _widget;
  final BuildContext context;
  final void Function(VoidCallback) _invalidate;
  final State<StatefulWidget> state;
  StateBinding(this._widget, this.context, this._invalidate)
    : state = _widget.createState() {
    if (state.mounted) throw StateError('State is already mounted');
    state._binding = this;
    state.initState();
  }
  void update(StatefulWidget next) {
    final previous = _widget;
    if (next.runtimeType != previous.runtimeType || next.key != previous.key) {
      throw StateError('Incompatible state update');
    }
    _widget = next;
    state.didUpdateWidget(previous);
  }

  Widget build() => context.guard(() => state.build(context));
  void dispose() {
    try {
      state.dispose();
    } finally {
      state._binding = null;
    }
  }
}

class Slot<T> {
  final String name;
  const Slot(this.name);
}

class PlatformSlot<T> extends Widget {
  final Slot<T> slot;
  final T data;
  final Widget fallback;
  const PlatformSlot(this.slot, this.data, {required this.fallback, super.key});
}

class SlotRegistry<H> {
  final _builders = <Object, H Function(dynamic)>{};
  final _layouts = <Object, H Function(dynamic, H Function(Widget))>{};
  void register<T>(Slot<T> slot, H Function(T) build) {
    _layouts.remove(slot);
    _builders[slot] = (dynamic data) => build(data as T);
  }

  /// Compose shared children in a platform layout using the current host.
  /// This preserves their inherited theme, routing and platform services.
  void registerLayout<T>(
    Slot<T> slot,
    H Function(T data, H Function(Widget) render) build,
  ) {
    _builders.remove(slot);
    _layouts[slot] = (dynamic data, render) => build(data as T, render);
  }

  H? resolve(PlatformSlot slot) => _builders[slot.slot]?.call(slot.data);

  H build(PlatformSlot slot, H Function(Widget) render) =>
      _layouts[slot.slot]?.call(slot.data, render) ??
      resolve(slot) ??
      render(slot.fallback);
}
