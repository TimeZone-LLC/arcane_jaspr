import 'package:arcane_ui/src/runtime.dart';

enum GestureType { press, secondaryPress, doublePress, longPress }

class OnHover extends Widget {
  final void Function(bool hovering) action;
  final Widget child;

  const OnHover({required this.action, required this.child, super.key});
}

class OnGesture extends Widget {
  final GestureType type;
  final Widget child;
  final void Function() action;

  const OnGesture({
    required this.type,
    required this.child,
    required this.action,
    super.key,
  });

  const OnGesture.press({required this.child, required this.action, super.key})
    : type = GestureType.press;

  const OnGesture.secondaryPress({
    required this.child,
    required this.action,
    super.key,
  }) : type = GestureType.secondaryPress;

  const OnGesture.doublePress({
    required this.child,
    required this.action,
    super.key,
  }) : type = GestureType.doublePress;

  const OnGesture.longPress({
    required this.child,
    required this.action,
    super.key,
  }) : type = GestureType.longPress;
}
