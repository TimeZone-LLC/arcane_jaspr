import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

StateBinding mount(String style, double width) {
  final theme = originalStyles.firstWhere((s) => s.id == style).theme;
  final preview =
      showcaseDemo('button', viewportWidth: width) as StatefulWidget;
  final context = BuildContext(
    (type) => type == Theme ? Theme(data: theme, child: preview) : null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  final state = StateBinding(preview, context, (change) => change());
  addTearDown(state.dispose);
  return state;
}

Iterable<Widget> widgets(StateBinding preview) {
  Iterable<Widget> visit(Widget w) sync* {
    yield w;
    switch (w) {
      case Flex(:final children) ||
          Wrap(:final children) ||
          Stack(:final children):
        yield* children.expand(visit);
      case Container(child: final child?) ||
          ArcaneThemeProvider(:final child) ||
          SingleChildScrollView(:final child) ||
          Positioned(:final child) ||
          Align(:final child):
        yield* visit(child);
      case Builder():
        yield* visit(w.build(preview.context));
      case LayoutBuilder():
        yield* visit(
          w.builder(preview.context, const BoxConstraints(maxWidth: 320)),
        );
    }
  }

  return visit(preview.build());
}

void main() {
  test('Minimalism frames the live sample and shows its Jaspr source', () {
    for (final (width, height) in [(720.0, 362), (721.0, 322)]) {
      final items = widgets(mount('minimalism', width)).toList();
      expect(items.whereType<ArcaneSelect>(), isEmpty);
      final frame = items.whereType<Container>().singleWhere(
        (c) => c.constraints?.minHeight == height,
      );
      expect(frame.decoration?.border?.width, 1);
      expect(items.whereType<Text>().map((t) => t.data), [
        'Code',
        jasprCode('button'),
      ]);
    }
  });

  test('ASCII keeps the dotted stage while toggling its source', () {
    final preview = mount('ascii', 320);
    Card action(String label) =>
        widgets(preview)
            .whereType<Card>()
            .singleWhere((c) => c.ariaLabel == label);
    bool shown() =>
        widgets(preview)
            .whereType<Text>()
            .any((t) => t.data == jasprCode('button'));
    final bottom = widgets(preview)
        .whereType<Text>()
        .singleWhere((t) => t.data.startsWith('╰'));
    expect(bottom.data, '╰${'┄' * 360}');
    expect(bottom.style?.fontSize, 16);
    expect(bottom.overflow, TextOverflow.clip);
    expect(bottom.wrap, isFalse);
    expect(shown(), isTrue);
    expect(widgets(preview).whereType<ArcaneSelect>(), isEmpty);
    action('Hide code').onTap!();
    expect(shown(), isFalse);
    expect(
      widgets(preview).whereType<AsciiFrame>().single.style,
      AsciiFrameStyle.dotted,
    );
    expect(action('Copy code').onTap, isNotNull);
    action('View code').onTap!();
    expect(shown(), isTrue);
  });
}
