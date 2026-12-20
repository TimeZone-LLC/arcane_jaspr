import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/demos.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

StateBinding mount(String style, double width, {String component = 'button'}) {
  final theme = originalStyles.firstWhere((s) => s.id == style).theme;
  final preview =
      showcaseDemo(component, viewportWidth: width) as StatefulWidget;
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

Iterable<Widget> widgets(
  StateBinding preview, {
  BoxConstraints bounds = const BoxConstraints(maxWidth: 320),
}) {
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
        yield* visit(w.builder(preview.context, bounds));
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

  test('ASCII corner art requires 46rem inside the preview padding', () {
    final preview = mount('ascii', 1440, component: 'chart');
    for (final scale in [1.0, 1.5, 2.0]) {
      AsciiFrame frame(double width) => widgets(
        preview,
        bounds: BoxConstraints(maxWidth: width, textScale: scale),
      ).whereType<AsciiFrame>().single;
      expect(frame(768 * scale - 1).motif, isNull);
      final wide = frame(768 * scale);
      expect(wide.motif, startsWith('⠙⠷⣄⡀    ·'));
      expect(wide.alternateMotif, startsWith('⠙⠷⣄⡀    +'));
    }
  });

  test('ASCII menu and hover card leave room for their popups', () {
    for (final width in [320.0, 1440.0]) {
      for (final menu in [true, false]) {
        final preview = mount(
          'ascii',
          width,
          component: menu ? 'navigation-menu' : 'hover-card',
        );
        final frame = widgets(preview).whereType<AsciiFrame>().single;
        final sample = frame.child as Container;
        expect(
          sample.alignment,
          menu ? Alignment.topCenter : Alignment.bottomCenter,
        );
        expect(menu ? sample.padding!.top : sample.padding!.bottom, 48);
      }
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
