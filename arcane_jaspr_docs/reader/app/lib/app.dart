import 'dart:convert';
import 'dart:math' as math;

import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/layers.dart';
import 'package:arcane_docs/reader_art.dart';
import 'package:arcane_lexicon_core/arcane_lexicon_core.dart';
import 'package:arcane_ui/arcane_ui.dart';

const _theme = ArcaneTheme(
  'Arcane Docs',
  columns: ArcaneTheme.grid,
  fonts: FontConfig.system(),
  radius: 9,
  colors: Palette(
    0xffffffff,
    0xfff7f7fb,
    0xff1b1928,
    0xff625f74,
    0xff6142cf,
    0xffffffff,
  ),
  darkColors: Palette(
    0xff13131c,
    0xff1c1c29,
    0xfff3f2ff,
    0xffb8b6cd,
    0xffb59cff,
    0xff151124,
  ),
);
const _themes = [_theme, ...ArcaneTheme.presets];
final _pages = {for (final page in book.pages) page.id: page};
const _start = 'jaspr/docs';

String _section(LexiconPage page) {
  if (page.id.startsWith('lexicon')) {
    return page.id == 'lexicon' ? 'Overview' : page.section;
  }
  if (page.id.contains('/components/')) {
    return 'Components';
  }
  if (page.id.contains('/styles/')) return 'Styles';
  if (page.id.contains('/concepts/')) return 'Concepts';
  if (page.id.startsWith('jaspr/guides/')) return 'Guides';
  if (['jaspr/ascii', 'jaspr/minimalism', 'jaspr/styling'].contains(page.id)) {
    return 'Themes';
  }
  return 'Get started';
}

final _jaspr = [
  for (final id in [
    _start,
    'jaspr/docs/installation',
    'jaspr/docs/quick-start',
    'jaspr/docs/why-jaspr',
    'jaspr/docs/components-catalog',
    'jaspr',
  ])
    _pages[id]!,
  for (final group in ['Concepts', 'Components', 'Styles', 'Themes', 'Guides'])
    for (final p in book.pages)
      if (p.id.startsWith('jaspr/') && _section(p) == group) p,
];
final _lexicon = book.pages.where((p) => p.id.startsWith('lexicon')).toList();

class DocsApp extends StatefulWidget {
  const DocsApp({super.key});
  @override
  State<DocsApp> createState() => _DocsState();
}

typedef _Route = ({String id, bool browse});

class _DocsState extends State<DocsApp> {
  Router<_Route>? router;
  _Route current = (id: _start, browse: false);
  LexiconPage get page => _pages[current.id]!;
  bool get lexicon => current.id.startsWith('lexicon');
  List<LexiconPage> get collection => lexicon ? _lexicon : _jaspr;
  final saved = <String>{};
  String query = '';
  bool showSaved = false;
  bool? dark;
  ArcaneTheme readerTheme = _theme;
  bool edited = false;
  final collapsed = <String>{'Components', 'Styles'};
  Future<void> pending = Future.value();

  @override
  void initState() {
    super.initState();
    if (!context.isServer) _restore();
  }

  Future<void> _restore() async {
    final result = await context.services.call(
      Operation.read,
      'docs.preferences',
    );
    if (!mounted || edited || result.value == null) return;
    try {
      final data = jsonDecode(result.value!);
      if (data is! Map) return;
      setState(() {
        if (data['dark'] is bool) dark = data['dark'] as bool;
        readerTheme =
            _themes.where((t) => t.name == data['theme']).firstOrNull ?? _theme;
        if (data['saved'] case final List items) {
          saved.addAll(items.whereType<String>().where(_pages.containsKey));
        }
      });
    } on FormatException {
      // A damaged preference must not prevent opening the bundled book.
    }
  }

  void persist(VoidCallback edit) {
    setState(() {
      edited = true;
      edit();
    });
    final services = context.services;
    final value = jsonEncode({
      'saved': saved.toList(),
      'dark': dark,
      'theme': readerTheme.name,
    });
    pending = pending.then((_) async {
      final result = await services.call(Operation.write, (
        key: 'docs.preferences',
        value: value,
      ));
      if (!result.ok && mounted) {
        context.notify('Changes will last for this session.');
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final history = Routes.of(context);
    if (history == null || history == router?.history) return;
    router?.dispose();
    router = Router<_Route>(
      history: history,
      initial: current,
      parse: (uri) {
        final id = uri.path == '/' ? _start : uri.pathSegments.join('/');
        return _pages.containsKey(id)
            ? (id: id, browse: uri.queryParameters['browse'] == '1')
            : null;
      },
      encode: (r) => Uri(
        path: '/${r.id}',
        queryParameters: r.browse ? {'browse': '1'} : null,
      ),
      onChanged: (r) => setState(() {
        final changed = r.id != current.id;
        current = r;
        if (changed || !r.browse) {
          query = '';
          showSaved = false;
          collapsed.remove(_section(page));
        }
      }),
    );
    current = router!.current;
    collapsed.remove(_section(page));
  }

  @override
  void dispose() {
    router?.dispose();
    super.dispose();
  }

  void open(LexiconPage target) {
    router?.go((
      id: target.id,
      browse: false,
    ), replace: current.browse || current.id == target.id);
  }

  Widget action(String name, IconData icon, VoidCallback tap, {bool? active}) =>
      Button(
        icon: icon(),
        semanticLabel: name,
        variant: ButtonVariant.ghost,
        size: ButtonSize.iconMd,
        pressed: active,
        onPressed: tap,
      );

  Widget libraryTab(String name, bool selected, String id, Palette p) => Card(
    href: '#/$id',
    onNavigate: (_) => open(_pages[id]!),
    ariaLabel: name,
    border: false,
    variant: CardVariant.ghost,
    backgroundColor: selected ? Color(p.accent) : null,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Text(
      name,
      selectable: false,
      size: FontSize.sm,
      weight: FontWeight.w600,
      color: selected ? TextColor.onPrimary : TextColor.primary,
    ),
  );

  Widget themePicker() => ArcaneSelect(
    ariaLabel: 'Reader theme',
    value: readerTheme.name,
    fullWidth: true,
    options: [
      for (final t in _themes) ArcaneSelectOption(label: t.name, value: t.name),
    ],
    onChanged: (name) => persist(() {
      readerTheme = _themes.firstWhere((t) => t.name == name);
    }),
  );

  Widget header(bool wide, bool night, Palette p, bool tiny) => Padding(
    padding: EdgeInsets.symmetric(horizontal: wide ? 24 : 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: wide ? 12 : 2,
      children: [
        if (!wide)
          action(
            current.browse ? 'Close navigation' : 'Browse docs',
            current.browse ? ArcaneIcon.x : ArcaneIcon.menu,
            () => router?.go((
              id: current.id,
              browse: !current.browse,
            ), replace: current.browse),
          ),
        if (wide)
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color(p.accent),
              borderRadius: Radius.md,
            ),
            child: Icon.catalogue(ArcaneIcon.bookOpen, tint: Color(p.onAccent)),
          ),
        Expanded(
          child: Text(
            'Arcane Docs',
            size: tiny ? FontSize.sm : FontSize.lg,
            maxLines: 1,
            weight: FontWeight.bold,
            letterSpacing: LetterSpacing.tight,
          ),
        ),
        if (wide) ...[
          libraryTab('Jaspr', !lexicon, _start, p),
          libraryTab('Lexicon', lexicon, 'lexicon', p),
          const SizedBox(width: 6),
          ArcaneIcon.palette(),
          SizedBox(width: 178, child: themePicker()),
        ],
        action(
          night ? 'Light mode' : 'Dark mode',
          night ? ArcaneIcon.sun : ArcaneIcon.moon,
          () => persist(() => dark = !night),
        ),
        action(
          saved.contains(page.id) ? 'Unsave this article' : 'Save this article',
          saved.contains(page.id)
              ? ArcaneIcon.bookmarkCheck
              : ArcaneIcon.bookmark,
          () => persist(() {
            if (!saved.remove(page.id)) saved.add(page.id);
          }),
          active: saved.contains(page.id),
        ),
      ],
    ),
  );

  Widget entry(LexiconPage item, Palette p, {bool subtitle = false}) {
    final active = item == page;
    return Card(
      key: Key(item.id),
      fillWidth: true,
      href: '#/${item.id}',
      onNavigate: (_) => open(item),
      ariaLabel: item.title,
      border: false,
      variant: CardVariant.ghost,
      backgroundColor: active ? Color(p.accent) : null,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 3,
        children: [
          Text(
            item.title,
            size: FontSize.sm,
            lineHeight: LineHeight.normal,
            selectable: false,
            color: active ? TextColor.onPrimary : TextColor.primary,
            weight: active ? FontWeight.w700 : FontWeight.w500,
          ),
          if (subtitle)
            Text(
              '${item.id.startsWith("lexicon") ? "Lexicon" : "Jaspr"}  /  ${_section(item)}',
              color: active ? TextColor.onPrimary : TextColor.muted,
              size: FontSize.xs,
            ),
        ],
      ),
    );
  }

  Widget sidebar(double height, bool wide, Palette p) {
    final groups = <String, List<LexiconPage>>{};
    for (final item in collection) {
      (groups[_section(item)] ??= []).add(item);
    }
    final filtering = query.trim().isNotEmpty || showSaved;
    final results = filtering
        ? book
              .search(query)
              .where((item) => !showSaved || saved.contains(item.id))
              .toList()
        : <LexiconPage>[];
    return Container(
      color: Color(p.surface),
      child: ArcaneScrollArea(
        label: 'Documentation navigation',
        height: height,
        scrollbarSize: 5,
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!wide) ...[
              Wrap(
                spacing: 4,
                children: [
                  libraryTab('Jaspr', !lexicon, _start, p),
                  libraryTab('Lexicon', lexicon, 'lexicon', p),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ArcaneIcon.palette(),
                  Expanded(child: themePicker()),
                ],
              ),
              const SizedBox(height: 12),
            ],
            TextInput(
              value: query,
              id: 'docs-search',
              name: 'Search docs',
              placeholder: 'Search docs',
              prefix: SizedBox(
                width: 28,
                height: 36,
                child: Center(child: ArcaneIcon.search(size: IconSize.sm)),
              ),
              fullWidth: true,
              suffix: query.isEmpty
                  ? null
                  : action(
                      'Clear search',
                      ArcaneIcon.x,
                      () => setState(() => query = ''),
                    ),
              onChanged: (v) => setState(() => query = v),
              onSubmitted: (_) {
                if (results.isNotEmpty) open(results.first);
              },
            ),
            const SizedBox(height: 10),
            Card(
              fillWidth: true,
              ariaLabel: 'Saved pages',
              pressed: showSaved,
              onTap: () => setState(() => showSaved = !showSaved),
              variant: CardVariant.ghost,
              backgroundColor: showSaved ? Color(p.accent) : null,
              border: false,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                spacing: 10,
                children: [
                  Icon.catalogue(
                    ArcaneIcon.bookmark,
                    size: IconSize.sm,
                    tint: Color(showSaved ? p.onAccent : p.ink),
                  ),
                  Expanded(
                    child: Text(
                      'Saved',
                      color: showSaved
                          ? TextColor.onPrimary
                          : TextColor.primary,
                      size: FontSize.sm,
                      weight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${saved.length}',
                    size: FontSize.sm,
                    color: showSaved ? TextColor.onPrimary : TextColor.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(height: 1, color: Color(p.ink).withAlpha(26)),
            if (filtering) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                child: Text(
                  results.isEmpty
                      ? (query.isEmpty
                            ? 'Use the bookmark icon to save a page.'
                            : 'No pages found')
                      : '${results.length} ${results.length == 1 ? "page" : "pages"}',
                  muted: true,
                  size: FontSize.sm,
                ),
              ),
              for (final result in results) entry(result, p, subtitle: true),
            ] else
              for (final group in groups.entries) ...[
                const SizedBox(height: 12),
                Card(
                  fillWidth: true,
                  border: false,
                  variant: CardVariant.ghost,
                  ariaLabel: group.key,
                  onTap: () => setState(() {
                    if (!collapsed.remove(group.key)) collapsed.add(group.key);
                  }),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.key,
                          weight: FontWeight.bold,
                          size: FontSize.sm,
                        ),
                      ),
                      Icon.catalogue(
                        collapsed.contains(group.key)
                            ? ArcaneIcon.chevronRight
                            : ArcaneIcon.chevronDown,
                        size: IconSize.sm,
                        tint: Color(p.muted),
                      ),
                    ],
                  ),
                ),
                if (!collapsed.contains(group.key))
                  for (final item in group.value) entry(item, p),
              ],
          ],
        ),
      ),
    );
  }

  Widget hero(bool art, bool compact, ArcaneTheme theme) {
    final p = theme.colors;
    final branded = readerTheme == _theme && p != Palette.contrast;
    final classic = theme.surfaceStyle == SurfaceStyle.classic;
    final ink = classic ? p.onAccent : p.ink;
    return Card(
      variant: CardVariant.flat,
      border: !branded,
      fillWidth: true,
      borderRadius: branded ? 16 : theme.radius,
      backgroundColor: Color(
        branded
            ? 0xff19162f
            : classic
            ? p.accent
            : p.surface,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 21 : 32,
        vertical: art && branded ? 8 : 24,
      ),
      child: Row(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                Text(
                  lexicon ? 'ARCANE LEXICON' : 'ARCANE JASPR',
                  size: FontSize.xs,
                  letterSpacing: LetterSpacing.wider,
                  weight: FontWeight.w700,
                  style: TextStyle(
                    color: Color(
                      branded
                          ? 0xffc3b4ff
                          : classic
                          ? ink
                          : p.textInk(p.accent),
                    ),
                  ),
                ),
                Text(
                  page.title,
                  role: TextRole.title,
                  heading: true,
                  size: compact ? FontSize.xl3 : FontSize.xl4,
                  style: TextStyle(color: Color(branded ? 0xffffffff : ink)),
                  letterSpacing: LetterSpacing.tight,
                  lineHeight: LineHeight.tight,
                ),
                Text(
                  lexicon
                      ? 'Turn Markdown files into a searchable documentation site.'
                      : 'Build web interfaces with Dart widgets that render as HTML.',
                  size: FontSize.base,
                  style: TextStyle(
                    color: Color(
                      branded
                          ? 0xffddd9f2
                          : classic
                          ? ink
                          : p.muted,
                    ),
                  ),
                  lineHeight: LineHeight.normal,
                ),
              ],
            ),
          ),
          if (art)
            if (branded)
              Image.memory(layers, alt: '', height: 192, width: 260)
            else
              readerArt(theme),
        ],
      ),
    );
  }

  Widget article(double height, double width, double scale, ArcaneTheme theme) {
    final compact = width < 590 * scale;
    final intro = page.id == _start || page.id == 'lexicon';
    final index = collection.indexOf(page);
    final padding = width < 500 ? 17.0 : 36.0;
    return ArcaneScrollArea(
      key: Key(page.id),
      height: height,
      label: 'Article',
      scrollbarSize: 6,
      child: Center(
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 900),
          padding: EdgeInsets.fromLTRB(padding, compact ? 20 : 32, padding, 52),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 20,
            children: [
              if (intro) ...[
                hero(width >= 720 * scale, compact, theme),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Button(
                      label: lexicon ? 'Installation' : 'Quick Start',
                      icon: ArcaneIcon.rocket(size: IconSize.sm),
                      onPressed: () => open(
                        _pages[lexicon
                            ? 'lexicon/guide/basics/installation'
                            : 'jaspr/docs/quick-start']!,
                      ),
                    ),
                    Button.outline(
                      label: lexicon ? 'Features' : 'Components',
                      icon: ArcaneIcon.boxes(size: IconSize.sm),
                      onPressed: () => open(
                        _pages[lexicon
                            ? 'lexicon/features'
                            : 'jaspr/docs/components-catalog']!,
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Wrap(
                  spacing: 9,
                  children: [
                    Text(
                      lexicon ? 'Lexicon' : 'Jaspr',
                      size: FontSize.sm,
                      color: TextColor.accent,
                      weight: FontWeight.w600,
                    ),
                    ArcaneIcon.chevronRight(size: IconSize.sm),
                    Text(_section(page), size: FontSize.sm, muted: true),
                  ],
                ),
                Text(
                  page.title,
                  role: TextRole.title,
                  heading: true,
                  size: compact ? FontSize.xl3 : FontSize.xl4,
                  lineHeight: LineHeight.tight,
                  letterSpacing: LetterSpacing.tight,
                ),
              ],
              Article(key: Key(page.id), page: page, open: open),
              const SizedBox(height: 6),
              Container(
                height: 1,
                color: Color(theme.colors.ink).withAlpha(32),
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 10,
                runSpacing: 8,
                children: [
                  if (index > 0)
                    Button.outline(
                      label: collection[index - 1].title,
                      icon: ArcaneIcon.arrowLeft(size: IconSize.sm),
                      onPressed: () => open(collection[index - 1]),
                    ),
                  if (index + 1 < collection.length)
                    Button.outline(
                      label: collection[index + 1].title,
                      icon: ArcaneIcon.arrowRight(size: IconSize.sm),
                      iconPosition: ButtonIconPosition.trailing,
                      onPressed: () => open(collection[index + 1]),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appearance = context.systemAppearance;
    final night = dark ?? appearance.brightness == Brightness.dark;
    return ArcaneThemeProvider(
      theme: readerTheme,
      brightness: night ? Brightness.dark : Brightness.light,
      highContrast: appearance.highContrast,
      reduceMotion: appearance.reduceMotion,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (c, b) {
            final wide = b.maxWidth >= 820 * b.textScale;
            final panel = wide
                ? math.min(314.0, 264 * b.textScale)
                : b.maxWidth;
            final top = math.max(wide ? 76.0 : 62.0, 44 * b.textScale + 16);
            final height = math.max(80.0, b.maxHeight - top - 1);
            final p = c.theme.colors;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: top,
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: double.infinity,
                    child: header(
                      wide,
                      night,
                      p,
                      b.maxWidth < 340 * b.textScale,
                    ),
                  ),
                ),
                Container(height: 1, color: Color(p.ink).withAlpha(26)),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: panel, child: sidebar(height, true, p)),
                      Container(
                        width: 1,
                        height: height,
                        color: Color(p.ink).withAlpha(24),
                      ),
                      Expanded(
                        child: article(
                          height,
                          b.maxWidth - panel - 1,
                          b.textScale,
                          c.theme,
                        ),
                      ),
                    ],
                  )
                else if (current.browse)
                  sidebar(height, false, p)
                else
                  article(height, b.maxWidth, b.textScale, c.theme),
              ],
            );
          },
        ),
      ),
    );
  }
}
