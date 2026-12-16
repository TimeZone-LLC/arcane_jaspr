import 'package:jaspr/jaspr.dart';
import 'package:arcane_jaspr_ascii/src/art.dart';
import 'package:arcane_jaspr/core/rendering/base/text_area_render_base.dart';

class AsciiTextArea extends TextAreaRenderBase {
  const AsciiTextArea(super.props, {super.key});

  @override
  Component wrapTextArea(Component input) =>
      AsciiFrame(child: input, classes: 'ascii-field');
  @override
  String get classPrefix => 'ascii';

  @override
  String get wrapperGap => '0.3rem';

  @override
  Map<String, String> textAreaStyles({
    required bool hasError,
    required bool isDisabled,
    required bool isReadOnly,
  }) => <String, String>{
    'padding': '0.4rem 0.5rem',
    'font-size': '1rem',
    'font-family': 'var(--font-sans)',
    'line-height': '1.4',
    'background-color': 'transparent',
    'color': 'var(--foreground)',
    'caret-color': 'var(--foreground)',
    'border': '0',
    'border-radius': '0',
    'box-shadow': 'none',
    'display': 'block',
    'width': '100%',
    'transition': 'none',
  };

  @override
  Map<String, String> labelStyles() => const <String, String>{
    'font-size': '1rem',
    'font-weight': '700',
    'color': 'var(--foreground)',
  };

  @override
  Map<String, String> errorStyles() => const <String, String>{
    'font-size': '1rem',
    'color': 'var(--destructive)',
  };

  @override
  Map<String, String> helperStyles() => const <String, String>{
    'font-size': '1rem',
    'color': 'var(--foreground)',
  };
}
