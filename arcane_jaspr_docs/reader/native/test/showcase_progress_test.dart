import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (id, inset) in [('win95', 24.0), ('neubrutalism', 44.0)]) {
    test('$id progress keeps the inset inside the Flutter fallback', () {
      final style = originalStyles.firstWhere((s) => s.id == id);
      final preview = showcaseDemo('progress', viewportWidth: 1440);
      final context = BuildContext(
        (type) =>
            type == Theme ? Theme(data: style.theme, child: preview) : null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      StateBinding mount(Widget widget) {
        final state = StateBinding(
          widget as StatefulWidget,
          context,
          (f) => f(),
        );
        addTearDown(state.dispose);
        return state;
      }

      Iterable<Widget> samples(Widget widget) sync* {
        switch (widget) {
          case Flex(:final children) ||
              Wrap(:final children) ||
              Stack(:final children):
            yield* children.expand(samples);
          case Card(child: final child?) ||
              Container(child: final child?) ||
              ArcaneThemeProvider(:final child) ||
              Align(:final child) ||
              Positioned(:final child) ||
              SingleChildScrollView(:final child):
            yield* samples(child);
          case Builder():
            yield* samples(widget.build(context));
          case LayoutBuilder():
            yield* samples(
              widget.builder(context, const BoxConstraints(maxWidth: 800)),
            );
          case PlatformSlot() when widget.slot == boxedDemo:
            yield widget.fallback;
        }
      }

      final sample = mount(samples(mount(preview).build()).single);
      for (var step = 0; step < 4; step++) {
        final padding = sample.build() as Padding;
        expect(padding.padding!.top, inset);
        expect(padding.padding!.bottom, inset);
        final controls = (padding.child! as ArcaneBox).child as Collection;
        final action = controls.children.last as Button;
        expect(
          action.label,
          step < 3 ? 'Advance progress' : 'Restart progress',
        );
        action.onPressed!();
      }
    });
  }
}
