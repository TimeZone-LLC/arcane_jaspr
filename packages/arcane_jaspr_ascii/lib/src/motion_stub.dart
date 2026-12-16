import 'package:jaspr/jaspr.dart';

abstract final class AsciiMotion {
  static void initialize() {}
  static void Function() listen(void Function() notify) => () {};
  static bool get reduced => false;
  static double get intensity => 1;
  static set intensity(double value) {}
  static bool get enabled => true;
  static set enabled(bool value) {}
  static void Function() watch(
    BuildContext context,
    void Function() onTick, {
    void Function(double, double)? resize,
    void Function(double?, double?)? pointer,
  }) => watchFrames(
    context,
    (_) => onTick(),
    resize: resize,
    pointer: pointer,
    continuous: false,
  );

  static void Function() watchFrames(
    BuildContext context,
    void Function(double) onFrame, {
    bool continuous = true,
    void Function(double, double)? resize,
    void Function(double?, double?)? pointer,
  }) => () {};
}
