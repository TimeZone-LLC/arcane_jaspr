import 'dart:async';

import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr_minimalism/arcane_jaspr_minimalism.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';
import 'package:arcane_jaspr_neon/arcane_jaspr_neon.dart';
import 'package:arcane_jaspr_neubrutalism/arcane_jaspr_neubrutalism.dart';
import 'package:arcane_jaspr_shadcn/arcane_jaspr_shadcn.dart';
import 'package:arcane_jaspr_win95/arcane_jaspr_win95.dart';
import 'package:arcane_neon_web/components/demo_registry.dart';
import 'package:arcane_neon_web/components/interactive_demo_events_stub.dart'
    if (dart.library.js_interop) 'package:arcane_neon_web/components/interactive_demo_events_web.dart';
import 'package:arcane_neon_web/components/interactive_demo_stylesheet_stub.dart'
    if (dart.library.js_interop) 'package:arcane_neon_web/components/interactive_demo_stylesheet_web.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' as jaspr;
import 'package:jaspr/jaspr.dart' show client;

const Map<String, ArcaneStylesheet> clientShadcnStylesheets =
    <String, ArcaneStylesheet>{
      'midnight': ShadcnStylesheet(theme: ShadcnTheme.midnight),
      'charcoal': ShadcnStylesheet(theme: ShadcnTheme.charcoal),
      'cream': ShadcnStylesheet(theme: ShadcnTheme.cream),
      'slate': ShadcnStylesheet(theme: ShadcnTheme.slate),
      'rose': ShadcnStylesheet(theme: ShadcnTheme.rose),
      'lavender': ShadcnStylesheet(theme: ShadcnTheme.lavender),
      'mint': ShadcnStylesheet(theme: ShadcnTheme.mint),
      'sky': ShadcnStylesheet(theme: ShadcnTheme.sky),
      'peach': ShadcnStylesheet(theme: ShadcnTheme.peach),
      'teal': ShadcnStylesheet(theme: ShadcnTheme.teal),
    };
const Map<String, ArcaneStylesheet> clientNeonStylesheets =
    <String, ArcaneStylesheet>{'green': NeonStylesheet(theme: NeonTheme.green)};
const Map<String, ArcaneStylesheet> clientNeubrutalismStylesheets =
    <String, ArcaneStylesheet>{
      'yellow': NeubrutalismStylesheet(theme: NeubrutalismTheme.yellow),
      'pink': NeubrutalismStylesheet(theme: NeubrutalismTheme.pink),
      'mint': NeubrutalismStylesheet(theme: NeubrutalismTheme.mint),
      'orange': NeubrutalismStylesheet(theme: NeubrutalismTheme.orange),
      'sky': NeubrutalismStylesheet(theme: NeubrutalismTheme.sky),
      'lavender': NeubrutalismStylesheet(theme: NeubrutalismTheme.lavender),
      'lime': NeubrutalismStylesheet(theme: NeubrutalismTheme.lime),
      'red': NeubrutalismStylesheet(theme: NeubrutalismTheme.red),
      'greyscale': NeubrutalismStylesheet(theme: NeubrutalismTheme.greyscale),
    };
const Map<String, ArcaneStylesheet> clientWin95Stylesheets =
    <String, ArcaneStylesheet>{
      'standard': Win95Stylesheet(theme: Win95Theme.standard),
      'rainyDay': Win95Stylesheet(theme: Win95Theme.rainyDay),
      'eggplant': Win95Stylesheet(theme: Win95Theme.eggplant),
      'desert': Win95Stylesheet(theme: Win95Theme.desert),
      'rose': Win95Stylesheet(theme: Win95Theme.rose),
    };
const ArcaneStylesheet selectedClientStylesheet = AsciiStylesheet();

@client
class InteractiveDemoPage extends StatelessWidget {
  final String componentType;

  const InteractiveDemoPage({required this.componentType, super.key});

  @override
  Widget build(BuildContext context) =>
      InteractiveDemo(componentType: componentType, expandCode: false);
}

class InteractiveDemo extends StatefulWidget {
  final String componentType;

  final bool expandCode;
  const InteractiveDemo({
    required this.componentType,
    this.expandCode = true,
    super.key,
  });

  @override
  State<InteractiveDemo> createState() => _InteractiveDemoState();
}

class _InteractiveDemoState extends State<InteractiveDemo> {
  final Map<String, bool> _boolValues = <String, bool>{};
  final Map<String, String> _stringValues = <String, String>{};
  final Map<String, double> _doubleValues = <String, double>{};
  final Map<String, int> _intValues = <String, int>{};
  DemoStyleListenerDisposer? _styleListenerDisposer;
  late bool _expanded = widget.expandCode;
  @override
  void initState() {
    super.initState();
    _styleListenerDisposer = registerDemoStyleListener(_handleStyleChanged);
  }

  @override
  void dispose() {
    _styleListenerDisposer?.call();
    super.dispose();
  }

  void _handleStyleChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    DemoStateController demoState = DemoStateController(
      boolValues: _boolValues,
      stringValues: _stringValues,
      doubleValues: _doubleValues,
      intValues: _intValues,
      notify: () => setState(() {}),
    );
    DemoDefinition? demo = demoRegistry[widget.componentType];
    String exampleCode = demo?.code ?? 'ArcaneComponent(/* configure props */)';
    Widget preview =
        demo?.previewBuilder(demoState) ??
        _buildMissingPreview(widget.componentType);
    ArcaneThemeProvider? parentTheme = ArcaneThemeProvider.of(context);
    ArcaneStylesheet stylesheet = resolveDemoStylesheet(
      parentTheme?.stylesheet,
      shadcnStylesheets: clientShadcnStylesheets,
      neonStylesheets: clientNeonStylesheets,
      neubrutalismStylesheets: clientNeubrutalismStylesheets,
      win95Stylesheets: clientWin95Stylesheets,
      asciiStylesheet: const AsciiStylesheet(),
      minimalismStylesheet: const MinimalismStylesheet(),
      fallbackStylesheet: selectedClientStylesheet,
    );
    Brightness brightness = resolveDemoBrightness(
      parentTheme?.brightness ?? Brightness.dark,
    );

    final ascii = stylesheet is AsciiStylesheet;
    final sample = dom.div(
      <Widget>[preview],
      classes: 'arcane-demo-preview-scope',
      attributes: {if (ascii) 'data-ascii-demo': widget.componentType},
    );
    return ArcaneThemeProvider(
      stylesheet: stylesheet,
      brightness: brightness,
      child: dom.div(<Widget>[
        jaspr.Component.element(
          tag: 'style',
          children: const <jaspr.Component>[dom.RawText(_previewScopeCss)],
        ),
        dom.div(const <Widget>[
          Text('Live Demo'),
        ], classes: 'arcane-demo-kicker'),
        dom.div(<Widget>[
          dom.span(<Widget>[
            Text('Component: ${widget.componentType}'),
          ], classes: 'arcane-demo-widget-meta'),
        ], classes: 'arcane-demo-meta'),
        dom.div(const <Widget>[
          Text('Preview + Code'),
        ], classes: 'arcane-demo-section-title'),
        if (ascii)
          AsciiFrame(classes: 'ascii-preview', child: sample)
        else
          sample,
        if ((_stringValues['action-result'] ?? '').isNotEmpty)
          dom.div(
            classes: 'arcane-demo-feedback',
            attributes: const {'role': 'status'},
            [Text(_stringValues['action-result']!)],
          ),
        dom.div(<Widget>[
          if (ascii)
            Button.ghost(
              label: _expanded ? 'Hide code' : 'View code',
              attributes: {'aria-expanded': '$_expanded'},
              onPressed: () => setState(() => _expanded = !_expanded),
            )
          else
            const Text('Code'),
          if (ascii)
            DemoCopyButton(
              exampleCode,
              onCopyFailed: () => setState(() => _expanded = true),
            ),
        ], classes: 'arcane-demo-code-label'),
        dom.pre(
          <jaspr.Component>[
            dom.code(
              <jaspr.Component>[jaspr.Component.text(exampleCode)],
              classes: 'language-dart',
              // CSS-generated line numbers stay out of selected and copied code.
              attributes: ascii
                  ? {
                      'data-lines': List.generate(
                        '\n'.allMatches(exampleCode.trimRight()).length + 1,
                        (i) => (i + 1).toString().padLeft(2, '0'),
                      ).join('\n'),
                    }
                  : null,
              styles: const dom.Styles(
                raw: <String, String>{'display': 'block'},
              ),
            ),
          ],
          classes: 'arcane-demo-code',
          attributes: {if (ascii && !_expanded) 'hidden': ''},
          styles: const dom.Styles(
            raw: <String, String>{
              'margin': '0',
              'padding': '16px',
              'background': 'transparent',
              'border': '0',
              'border-top': '1px solid var(--border)',
              'border-radius': '0',
              'overflow-x': 'auto',
            },
          ),
        ),
      ], classes: 'arcane-demo-panel'),
    );
  }

  Widget _buildMissingPreview(String componentType) {
    return dom.div(
      <Widget>[
        dom.div(const <Widget>[Text('!')], classes: 'arcane-demo-missing-icon'),
        dom.div(<Widget>[
          dom.div(const <Widget>[
            Text('No Demo Found'),
          ], classes: 'arcane-demo-missing-title'),
          dom.div(<Widget>[
            Text('No live preview is registered for "$componentType".'),
          ], classes: 'arcane-demo-missing-body'),
        ], classes: 'arcane-demo-missing-copy'),
      ],
      classes: 'arcane-demo-missing',
      attributes: const <String, String>{'role': 'status'},
    );
  }
}

class DemoCopyButton extends StatefulWidget {
  final String value, label;
  final void Function()? onCopyFailed;
  final String Function()? capture;
  const DemoCopyButton(
    this.value, {
    this.label = 'Copy',
    this.onCopyFailed,
    this.capture,
    super.key,
  });

  @override
  State<DemoCopyButton> createState() => _DemoCopyButtonState();
}

class _DemoCopyButtonState extends State<DemoCopyButton> {
  Timer? _timer;
  String? _feedback;
  bool _pending = false;

  @override
  void didUpdateWidget(covariant DemoCopyButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _timer?.cancel();
      _pending = false;
      _feedback = null;
    }
  }

  Future<void> _copy() async {
    final value = widget.value;
    setState(() => _pending = true);
    final copied = await copyDemoCode(widget.capture?.call() ?? value);
    if (!mounted || widget.value != value) return;
    _timer?.cancel();
    _pending = false;
    if (!copied) widget.onCopyFailed?.call();
    setState(() => _feedback = copied ? 'Copied' : 'Select text to copy');
    _timer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _feedback = null);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Button.secondary(
    label: _feedback ?? widget.label,
    onPressed: _copy,
    disabled: widget.value.isEmpty && widget.capture == null,
    loading: _pending,
    icon: _feedback == 'Copied'
        ? ArcaneIcon.check(size: IconSize.sm)
        : ArcaneIcon.copy(size: IconSize.sm),
    attributes: {
      'aria-live': 'polite',
      'data-copy-state': _feedback == 'Copied'
          ? 'success'
          : _pending
          ? 'loading'
          : 'idle',
    },
  );
}

const String _previewScopeCss = '''
.arcane-demo-panel {
  width: 100%;
  margin: 0 0 1.5rem;
  box-sizing: border-box;
}

.arcane-demo-kicker,
.arcane-demo-section-title,
.arcane-demo-code-label,
.arcane-demo-component-meta,
.arcane-demo-missing-title,
.arcane-demo-missing-body {
  box-sizing: border-box;
}

.arcane-demo-kicker {
  margin: 0 0 0.75rem;
  font-size: 0.8125rem;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: var(--muted-foreground);
}

.arcane-demo-meta {
  display: flex;
  align-items: center;
  gap: 0.75rem;
  margin: 0 0 1rem;
}

.arcane-demo-component-meta {
  display: inline-flex;
  align-items: center;
  padding: 0;
  border-radius: 0;
  background: transparent;
  color: var(--muted-foreground);
  font-size: 0.875rem;
  line-height: 1.25rem;
}

.arcane-demo-section-title {
  margin: 0 0 0.5rem;
  color: var(--foreground);
  font-size: 0.875rem;
  font-weight: 700;
}

.arcane-demo-preview-scope {
  position: relative;
  z-index: 1;
  overflow: visible;
  isolation: isolate;
  min-height: 180px;
  border-radius: var(--radius);
  clip-path: none;
  border: 1px solid var(--border);
  background: var(--card);
  box-shadow: none;
}

.arcane-demo-preview-scope::before,
.arcane-demo-preview-scope::after {
  content: none;
  display: none;
}

.arcane-demo-preview-scope > .arcane-box {
  position: relative;
  z-index: 2;
  width: 100%;
  min-height: inherit !important;
  border: 0 !important;
  border-radius: 0 !important;
  background: transparent !important;
  box-shadow: none !important;
}

.arcane-demo-preview-scope .arcane-dialog-overlay,
.arcane-demo-preview-scope .arcane-command-overlay,
.arcane-demo-preview-scope .arcane-sheet,
.arcane-demo-preview-scope .arcane-drawer-container,
.arcane-demo-preview-scope .arcane-dropdown-backdrop {
  position: absolute !important;
  inset: 0 !important;
  z-index: 25 !important;
  border-radius: inherit;
  overflow: hidden;
}

.arcane-demo-preview-scope .arcane-dialog-overlay {
  padding: 1rem !important;
}

.arcane-demo-preview-scope .arcane-command-overlay {
  padding: 1rem !important;
  padding-top: 1rem !important;
}

.arcane-demo-preview-scope .arcane-sheet-panel,
.arcane-demo-preview-scope .arcane-drawer {
  position: absolute !important;
  max-width: 100% !important;
  max-height: 100% !important;
}

.arcane-demo-preview-scope .arcane-command-dialog {
  max-width: min(640px, 100%) !important;
  max-height: 100% !important;
}

.arcane-demo-code {
  position: relative;
  margin-top: 1rem !important;
  clip-path: none;
  border-color: var(--border) !important;
  border-radius: var(--radius);
  background: var(--card) !important;
  box-shadow: none;
}

.arcane-demo-code code {
  color: var(--foreground);
  font-size: 0.8125rem;
  line-height: 1.65;
}

.arcane-demo-code-label {
  margin: 1rem 0 0.75rem;
  color: var(--muted-foreground);
  font-size: 0.875rem;
  font-weight: 700;
}

.arcane-demo-missing {
  display: flex;
  align-items: flex-start;
  gap: 0.875rem;
  width: min(100%, 44rem);
  margin: 0 auto;
  padding: 1rem;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--card);
  color: var(--foreground);
}

.arcane-demo-missing-icon {
  display: grid;
  place-items: center;
  flex: 0 0 auto;
  width: 1.625rem;
  height: 1.625rem;
  font-weight: 900;
  line-height: 1;
}

.arcane-demo-missing-title {
  font-weight: 800;
  line-height: 1.35;
}

.arcane-demo-missing-body {
  margin-top: 0.125rem;
  color: var(--muted-foreground);
  line-height: 1.45;
}
''';
