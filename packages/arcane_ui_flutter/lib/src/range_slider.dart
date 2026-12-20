import 'dart:ui' show SemanticsValidationResult;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/control_feedback.dart';
import 'package:arcane_ui_flutter/src/feedback.dart' show FieldTarget;
import 'package:arcane_ui_flutter/src/field_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Material handles dragging. Give each thumb its own named focus target,
/// including when both values occupy the same position.
class NativeRangeSlider extends StatefulWidget {
  final a.ArcaneSlider slider;
  final a.ArcaneTheme theme;
  final a.ArcaneFieldScope? scope;
  final Color color;
  final bool disabled;
  const NativeRangeSlider(
    this.slider,
    this.scope,
    this.color,
    this.disabled, {
    required this.theme,
    super.key,
  });

  @override
  State<NativeRangeSlider> createState() => _NativeRangeSliderState();
}

class _NativeRangeSliderState extends State<NativeRangeSlider> {
  final _start = FocusNode();
  final _end = FocusNode();

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slider = widget.slider;
    final scope = widget.scope;
    final start = scope == null ? _start : FieldTarget.of(context) ?? _start;
    final enabled =
        !widget.disabled && !slider.disabled && slider.onRangeChanged != null;
    final low = slider.effectiveMin, high = slider.effectiveMax;
    final id = slider.id ?? scope?.identifier;
    final name = slider.ariaLabel ?? scope?.label?.text ?? slider.name;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final unit = slider.step ?? (slider.max - slider.min) / 100;

    Widget thumb(bool upper) {
      final node = upper ? _end : start;
      final value = upper ? high : low;
      final floor = upper ? low : slider.min;
      final ceiling = upper ? slider.max : high;
      double target(double requested) =>
          slider.snap(requested).clamp(floor, ceiling);
      final previous = target(value - unit);
      final next = target(value + unit);
      void change(double requested) {
        if (!enabled) return;
        final n = target(requested);
        if (n == value) return;
        slider.changeRange(upper ? low : n, upper ? n : high);
      }

      return Positioned.fill(
        child: Align(
          alignment: AlignmentDirectional(
            2 * (value - slider.min) / (slider.max - slider.min) - 1,
            0,
          ),
          // FieldTarget may later belong to a single slider. Keep the
          // range-specific keyboard handler off the reusable field node.
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onKeyEvent: (_, event) {
              if (!enabled || event is KeyUpEvent) {
                return KeyEventResult.ignored;
              }
              final requested = switch (event.logicalKey) {
                LogicalKeyboardKey.arrowUp => next,
                LogicalKeyboardKey.arrowDown => previous,
                LogicalKeyboardKey.arrowRight => rtl ? previous : next,
                LogicalKeyboardKey.arrowLeft => rtl ? next : previous,
                LogicalKeyboardKey.home => floor,
                LogicalKeyboardKey.end => ceiling,
                LogicalKeyboardKey.pageUp => value + 10 * unit,
                LogicalKeyboardKey.pageDown => value - 10 * unit,
                _ => null,
              };
              if (requested == null) return KeyEventResult.ignored;
              change(requested);
              return KeyEventResult.handled;
            },
            child: Focus(
              focusNode: node,
              canRequestFocus: enabled,
              includeSemantics: false,
              child: Builder(
                builder: (context) {
                  final focused = Focus.of(context).hasFocus;
                  return Semantics(
                    container: true,
                    identifier: id == null
                        ? null
                        : '$id-${upper ? "max" : "min"}',
                    label: '$name ${upper ? "maximum" : "minimum"}',
                    hint: scope?.hint,
                    validationResult: scope?.invalid == true
                        ? SemanticsValidationResult.invalid
                        : SemanticsValidationResult.none,
                    slider: true,
                    enabled: enabled,
                    focusable: enabled,
                    focused: enabled ? focused : null,
                    value: slider.format(value),
                    increasedValue: enabled && next > value
                        ? slider.format(next)
                        : null,
                    decreasedValue: enabled && previous < value
                        ? slider.format(previous)
                        : null,
                    onIncrease: enabled && next > value
                        ? () => change(next)
                        : null,
                    onDecrease: enabled && previous < value
                        ? () => change(previous)
                        : null,
                    onFocus: enabled ? node.requestFocus : null,
                    child: _ThumbRing(focused: enabled && focused),
                  );
                },
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      identifier: id,
      container: true,
      explicitChildNodes: true,
      child: FocusTraversalGroup(
        policy: WidgetOrderTraversalPolicy(),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ExcludeFocus(
              child: ExcludeSemantics(
                child: FieldFeedback(
                  tracksDrag: true,
                  theme: widget.theme,
                  enabled: enabled,
                  child: RangeSlider(
                    overlayColor: noOverlay,
                    values: RangeValues(low, high),
                    min: slider.min,
                    max: slider.max,
                    divisions: slider.divisions,
                    activeColor: widget.color,
                    semanticFormatterCallback: slider.format,
                    onChanged: !enabled
                        ? null
                        : (values) {
                            if (values.start != low) {
                              start.requestFocus();
                            } else if (values.end != high) {
                              _end.requestFocus();
                            }
                            slider.changeRange(values.start, values.end);
                          },
                  ),
                ),
              ),
            ),
            thumb(false),
            thumb(true),
          ],
        ),
      ),
    );
  }
}

class _ThumbRing extends StatelessWidget {
  final bool focused;
  const _ThumbRing({required this.focused});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox.square(
      dimension: kMinInteractiveDimension,
      child: focused
          ? Center(
              child: Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 2,
                  ),
                ),
              ),
            )
          : null,
    ),
  );
}
