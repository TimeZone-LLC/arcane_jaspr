import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:characters/characters.dart';

/// The workbench uses taller family tabs and narrower paired motion actions.
class MinimalismButton extends Button {
  final bool familyTab;

  const MinimalismButton({
    required super.label,
    required super.variant,
    required super.onPressed,
    super.pressed,
    super.disabled,
    super.fullWidth,
    this.familyTab = false,
    super.key,
  });
}

/// Motion is optional. The final content must be readable without animation.
sealed class MinimalismWidget extends Widget {
  const MinimalismWidget({super.key});
  bool get animated;
}

final class MinimalismDatum extends MinimalismWidget {
  final String label;
  final String? value;
  @override
  final bool animated;

  const MinimalismDatum({
    required this.label,
    this.value,
    this.animated = true,
    super.key,
  });
}

enum MinimalismTextMotion { decode, typewriter, none }

final class MinimalismText extends MinimalismWidget {
  final String text;
  final MinimalismTextMotion motion;
  final TextStyle? style;
  final Duration duration, delay;
  final bool cursor;

  const MinimalismText(
    this.text, {
    this.motion = MinimalismTextMotion.decode,
    this.style,
    this.duration = const Duration(milliseconds: 900),
    this.delay = Duration.zero,
    this.cursor = false,
    super.key,
  });

  @override
  bool get animated =>
      text.isNotEmpty &&
      motion != MinimalismTextMotion.none &&
      duration > Duration.zero;

  /// Measure in grapheme clusters so emoji and combining marks appear together.
  List<MinimalismLetter> get letters {
    final units = text.characters.toList(growable: false);
    final span = duration.inMicroseconds.clamp(
      0,
      motion == MinimalismTextMotion.typewriter ? 1000 : 240000,
    );
    final interval = units.length <= 1
        ? 0
        : (duration.inMicroseconds - span) / (units.length - 1);
    return [
      for (var i = 0; i < units.length; i++)
        MinimalismLetter(
          units[i],
          i,
          (delay.isNegative ? Duration.zero : delay) +
              Duration(microseconds: (i * interval).round()),
          Duration(microseconds: span),
        ),
    ];
  }
}

final class MinimalismLetter {
  final String text;
  final int index;
  final Duration start, duration;
  const MinimalismLetter(this.text, this.index, this.start, this.duration);

  String glyph(int phase) {
    const marks = '+/=:._';
    return text.trim().isEmpty
        ? text
        : marks[(index + phase * 2) % marks.length];
  }
}

final class MinimalismOrbit extends MinimalismWidget {
  final List<Widget> children;
  @override
  final bool animated;
  final Duration duration;

  const MinimalismOrbit({
    this.children = const [],
    this.animated = true,
    this.duration = const Duration(seconds: 120),
    super.key,
  });

  int get count => children.isEmpty ? 4 : children.length;
  double phase(int index) => 35 + index * 360 / count;
  int inset(int index) => 18 + (index % 3) * 11;
  Duration period(int index) => Duration(
    milliseconds:
        (duration.inMilliseconds.clamp(1, 86400000) * (1 + index % 3 * 0.2))
            .round(),
  );
}

final class MinimalismReveal extends MinimalismWidget {
  final Widget child;
  @override
  final bool animated;
  final Duration delay, duration;

  const MinimalismReveal({
    required this.child,
    this.animated = true,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 700),
    super.key,
  });

  Duration get start =>
      Duration(milliseconds: delay.inMilliseconds.clamp(0, 60000));
  Duration get span =>
      Duration(milliseconds: duration.inMilliseconds.clamp(1, 60000));
}
