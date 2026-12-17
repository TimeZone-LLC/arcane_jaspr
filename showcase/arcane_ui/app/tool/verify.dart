import 'package:arcane_app/app.dart';
import 'package:arcane_ui/arcane_ui.dart';

/// Run this entry point with the standalone Dart SDK, without a host.
void main() {
  final errors = validateThemes([
    ...ArcaneTheme.presets,
    for (final scheme in AsciiScheme.values) scheme.theme,
  ]);
  if (errors.isNotEmpty) throw StateError(errors.join('\n'));
  final history = MemoryHistory();
  final routes = Routes(history: history, child: const Showcase());
  final context = BuildContext(
    (type) => type == Routes ? routes : null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  final state = StateBinding(const Showcase(), context, (update) => update());
  state.state.didChangeDependencies();
  for (final page in Page.values) {
    history.open(Uri(path: '/${page.name}'));
    final provider = state.build();
    if (provider is! ArcaneThemeProvider) {
      throw StateError('Expected a theme provider on $page');
    }
    final resolved = provider.build(context);
    final palette = provider.highContrast
        ? provider.theme.highContrastColors
        : provider.brightness == Brightness.dark
        ? provider.theme.darkColors
        : provider.theme.colors;
    if (resolved is! Theme ||
        resolved.child != provider.child ||
        resolved.child is! SafeArea ||
        resolved.data.colors != palette ||
        resolved.data.reducedMotion !=
            (provider.reduceMotion || provider.theme.reducedMotion)) {
      throw StateError('Incorrect theme or content on $page');
    }
  }
  state.dispose();
  history.dispose();
}
