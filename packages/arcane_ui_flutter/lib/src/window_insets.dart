import 'package:flutter/widgets.dart';

/// Scaffold consumes the keyboard inset when it resizes its body. Portals
/// still paint in the full window, even when opened inside a SafeArea.
class WindowInsets extends InheritedWidget {
  final EdgeInsets obscured;
  final double keyboardHeight;

  const WindowInsets._({
    required this.obscured,
    required this.keyboardHeight,
    required super.child,
  });

  static Widget capture(BuildContext context, Widget? child) {
    final insets = MediaQuery.viewInsetsOf(context);
    return WindowInsets._(
      obscured: MediaQuery.paddingOf(context) + insets,
      keyboardHeight: insets.bottom,
      child: child!,
    );
  }

  static WindowInsets of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WindowInsets>()!;

  @override
  bool updateShouldNotify(WindowInsets oldWidget) =>
      oldWidget.obscured != obscured ||
      oldWidget.keyboardHeight != keyboardHeight;
}
