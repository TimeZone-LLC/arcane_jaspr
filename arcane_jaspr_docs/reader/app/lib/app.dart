import 'dart:async' show Timer;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:math' as math;

import 'package:arcane_docs/article.dart';
import 'package:arcane_docs/book.dart';
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_lexicon_core/arcane_lexicon_core.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/card_face.dart' show classicSearchGlyph;
import 'package:markdown/markdown.dart' as md;

part 'footer.dart';
part 'navigation.dart';
part 'toolbar.dart';

final _pages = {for (final page in book.pages) page.id: page};
const _start = 'jaspr/docs';
// The original Lexicon index and its animated Home share one book entry.
const _lexiconDocs = 'lexicon/docs';
String _articleRoute(LexiconPage page) =>
    page.id == 'lexicon' ? _lexiconDocs : page.id;
LexiconPage? _pageFor(String route) =>
    _pages[route == _lexiconDocs ? 'lexicon' : route];

// Browsers scroll the document and pin these regions to its viewport.
// Native hosts keep the independently scrollable panes in the same Stack.
typedef ReaderFrame = ({
  Widget body,
  List<Widget> layers,
  String? picker,
  String themeLabel,
  String paletteLabel,
  VoidCallback dismissPicker,
  VoidCallback? dismissDrawer,
  String page,
  int reopens,
  double top,
  double outer,
  bool reserveScrollbar,
  String stylesheet,
  ThemePalette tokens,
  int controlBorder,
  int canvas,
  int canvasBorder,
  bool dark,
  void Function(String title) trackSection,
});

const readerFrame = Slot<ReaderFrame>('reader.frame');
const readerTarget = Slot<({Widget child, bool? expanded})>('reader.target');
const readerCovered = Slot<({Widget child, bool covered})>('reader.covered');
const readerMark = Slot<Widget>('reader.mark');
const readerToolbar = Slot<Widget>('reader.toolbar');
const readerSidebar = Slot<Widget>('reader.sidebar');
const readerOutline = Slot<Widget>('reader.outline');
const classicPanel = Slot<Widget>('reader.classic-panel');

Widget _region(Slot<Widget> slot, Widget child) =>
    PlatformSlot(slot, child, fallback: child);

// Native controls keep their focus and semantics when a layer is dismissed.
Widget _target(Widget child, {bool? expanded}) => PlatformSlot(readerTarget, (
  child: child,
  expanded: expanded,
), fallback: child);

Widget _covered(Widget child, bool covered) => PlatformSlot(readerCovered, (
  child: child,
  covered: covered,
), fallback: child);

class DocsApp extends StatefulWidget {
  /// Browser hosts can resolve the toolbar breakpoint using the same media
  /// query as the original styles, including WebKit's scrollbar treatment.
  final bool Function()? compactToolbar;
  const DocsApp({super.key, this.compactToolbar});
  @override
  State<DocsApp> createState() => _DocsState();
}

typedef _Route = ({String id, bool browse});

class _DocsState extends State<DocsApp> {
  Router<_Route>? router;
  _Route current = (id: _start, browse: false);
  int reopens = 0;
  LexiconPage get page => _pageFor(current.id)!;
  bool get lexicon => current.id.startsWith('lexicon');
  final saved = <String>{};
  String query = '';
  bool showSaved = false;
  bool? dark;
  final selections = <String, OriginalStyle>{};
  List<OriginalStyle> get styles => lexicon ? lexiconStyles : originalStyles;
  // The original sites start on different palettes. The picker order
  // alone does not identify the site's default.
  static final _lexiconDefault = lexiconStyles.firstWhere(
    (s) => s.id == 'neon' && s.palette == 'green',
  );
  OriginalStyle get style =>
      selections[styles.first.site] ??
      (lexicon ? _lexiconDefault : styles.first);
  final collapsed = <String>{
    'Components',
    'Style Reference',
    'Guides',
    'Basics',
  };
  final targets = ScrollTargetController();
  bool edited = false;
  bool contentsToggled = false;
  bool motionPaused = false;
  bool get systemReduced => context.systemAppearance.reduceMotion;
  void toggleMotion() {
    if (!systemReduced) setState(() => motionPaused = !motionPaused);
  }

  String? selectedHeading;
  bool? paletteMenu;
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
        for (final options in [originalStyles, lexiconStyles]) {
          final site = options.first.site;
          final key = data[site] ?? data['theme'];
          for (final option in options) {
            if (option.theme.name == key ||
                (key is String && key.toLowerCase() == option.id)) {
              selections[site] = option;
              break;
            }
          }
        }
        if (data['saved'] case final List items) {
          saved.addAll(
            items.whereType<String>().where((id) => _pageFor(id) != null),
          );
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
      for (final entry in selections.entries) entry.key: entry.value.theme.name,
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

  void revealPage() {
    for (final group in _groups(lexicon)) {
      if (group.pages.contains(page)) {
        collapsed.remove(group.name);
        if (group.parent != null) collapsed.remove(group.parent);
      }
    }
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
        return _pageFor(id) != null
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
        paletteMenu = null;
        if (changed) {
          selectedHeading = null;
          contentsToggled = false;
        }
        if (changed || !r.browse) {
          query = '';
          showSaved = false;
          revealPage();
        }
      }),
    );
    current = router!.current;
    revealPage();
  }

  @override
  void dispose() {
    router?.dispose();
    super.dispose();
  }

  void open(LexiconPage target) => openRoute(target.id);

  void openRoute(String id) {
    // Explicitly following the current page's link starts it at the top.
    // Drawer toggles and in-page section links keep the same reading position.
    final samePage = current.id == id;
    if (samePage) {
      reopens++;
      selectedHeading = null;
      if (current.browse) return toggleBrowse();
    }
    router?.go((id: id, browse: false), replace: current.browse || samePage);
  }

  void toggleBrowse() {
    final routes = router;
    if (routes == null) return;
    final history = routes.history;
    if (current.browse && history is MemoryHistory && history.canPop) {
      // Pop the drawer entry instead of replacing it with a duplicate
      // article. A deep link may have opened the drawer on a new page.
      final stack = history.snapshot();
      final previous = routes.parse(Uri.parse(stack[stack.length - 2]));
      if (previous == (id: current.id, browse: false)) {
        history.back();
        return;
      }
    }
    routes.go((
      id: current.id,
      browse: !current.browse,
    ), replace: current.browse);
  }

  void choose(OriginalStyle value) => persist(() {
    if (value.id != selections[value.site]?.id) selectedHeading = null;
    selections[value.site] = value;
    paletteMenu = null;
  });

  void toggleMenu(bool palettes) => setState(() {
    paletteMenu = paletteMenu == palettes ? null : palettes;
  });

  void dismissPicker() => setState(() => paletteMenu = null);

  void toggleGroup(String group) => setState(() {
    if (!collapsed.remove(group)) collapsed.add(group);
  });

  void selectHeading(String title) {
    targets.reveal(title);
    trackSection(title);
  }

  void trackSection(String title) {
    if (mounted && selectedHeading != title) {
      setState(() => selectedHeading = title);
    }
  }

  void toggleContents() => setState(() => contentsToggled = !contentsToggled);
  void search(String text) => setState(() {
    query = text;
    showSaved = false;
  });
  void toggleSaved() => setState(() {
    query = '';
    showSaved = !showSaved;
  });
  void bookmark() => persist(() {
    if (!saved.remove(current.id)) saved.add(current.id);
  });

  @override
  Widget build(BuildContext context) {
    final appearance = context.systemAppearance;
    // Jaspr starts light and Lexicon starts dark until the reader picks a mode.
    final night = dark ?? lexicon;
    return ArcaneThemeProvider(
      theme: style.themeFor(night),
      brightness: night ? Brightness.dark : Brightness.light,
      highContrast: appearance.highContrast,
      reduceMotion:
          appearance.reduceMotion ||
          (!lexicon && style.id == 'ascii' && motionPaused),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (c, b) =>
              _Layout(this, night ? style.dark : style.light, b, night).build(),
        ),
      ),
    );
  }
}

class _Layout {
  final _DocsState state;
  final OriginalChrome css;
  final BoxConstraints bounds;
  final bool night;
  _Layout(this.state, this.css, this.bounds, this.night);
  bool get ascii => css.id == 'ascii';
  bool get classic => css.id == 'win95';
  bool get neon => css.id == 'neon';
  bool get comic => css.id == 'neucomic';
  bool get brutal => comic || css.id == 'neubrutalism';
  bool get lexicon => state.lexicon;
  double get width => bounds.maxWidth;
  // Media queries and vw units use the entire browser viewport. The
  // measured width still determines how much space is available to draw.
  double get viewportWidth => bounds.viewportWidth ?? width;
  double get scaled => viewportWidth / bounds.textScale;
  late final bool compactToolbar = bounds.textScale == 1
      ? (state.widget.compactToolbar?.call() ?? scaled <= 720)
      : scaled <= 720;
  bool get desktop => scaled > 900;
  bool get asciiLanding =>
      ascii &&
      (state.current.id == 'jaspr' || state.current.id == 'jaspr/ascii');
  // The original keeps its 280px rail on tablets. The observatory takes
  // over that space only once the wide showcase layout starts.
  bool get drawer => !desktop || (asciiLanding && scaled > 1024);
  bool get toolbarSearch => desktop;
  bool get toolbarPickers => scaled > 600;
  bool get showToc =>
      scaled >
      (ascii
          ? 1024
          : brutal
          ? 1280
          : 1200);
  bool get standard => !ascii && !brutal && !classic;
  double get stroke => brutal ? (comic ? 1 : 3) : 1;
  int get line => ascii
      ? css.link
      : brutal
      ? css.controlBorder
      : css.border;
  int get accent => ascii ? css.tokens.secondaryForeground : css.link;
  double get inset => classic ? 8 : 0;
  double get panel => !drawer ? css.sidebarWidth + (classic ? 3 : 0) : 0;
  double get top => math.max(
    classic ? (scaled > 1024 ? 58 : 40) : css.topbarHeight,
    32 * bounds.textScale + 6,
  );
  double get height => math.max(1, bounds.maxHeight - top - inset);
  double get outer => ascii ? math.max(0, (width - 1728) / 2) : 0;
  double get available => math.max(1, width - 2 * (outer + inset) - panel);
  double get padX => classic
      ? 14 // The Win95 frame contributes another two pixels.
      : ascii
      ? (scaled <= 1024
            ? (viewportWidth * .03).clamp(13.6, 24)
            : (viewportWidth * .022).clamp(16, 36))
      : !desktop
      ? (brutal ? 16 : 20)
      : (viewportWidth * .04).clamp(brutal ? 20 : 24, 56);
  double get padY => classic
      ? 10
      : ascii
      ? (scaled <= 1024 ? 16 : 32)
      : !desktop
      ? (brutal ? 21.6 : 20)
      : brutal
      ? math.min(72, viewportWidth * .05)
      : (viewportWidth * .03).clamp(28, 48);
  double get columnGap => classic
      ? 3
      : ascii
      ? (viewportWidth * .02).clamp(16, 36)
      : brutal
      ? (viewportWidth * .03).clamp(16, 40)
      : (viewportWidth * .03).clamp(28, 48);

  Widget text(
    String data, {
    int? color,
    double? size,
    int? weight,
    String? family,
    bool wrap = false,
    bool decorative = false,
    bool underline = false,
    double height = 1.35,
    double? letterSpacing,
  }) => Text(
    data,
    selectable: false,
    excludeSemantics: decorative,
    maxLines: wrap ? null : 1,
    style: TextStyle(
      fontSize: size ?? css.navSize,
      fontFamily: family ?? css.bodyFont,
      letterSpacing: letterSpacing,
      fontWeight:
          FontWeight.values[((weight ?? css.navWeight) ~/ 100 - 1).clamp(0, 8)],
      height: height,
      color: Color(color ?? css.navInk),
      overflow: wrap ? null : TextOverflow.ellipsis,
      decoration: underline ? TextDecoration.underline : TextDecoration.none,
    ),
  );

  Widget click(
    String label,
    Widget child,
    VoidCallback action, {
    String? id,
    double radius = 0,
    ValueGetter<Widget>? feedbackChild,
    bool currentPage = false,
    bool fillWidth = false,
    bool? pressed,
    double restingOffset = 0,
    double feedbackOffset = 0,
  }) => Card(
    feedbackChild: feedbackChild,
    currentPage: currentPage,
    fillWidth: fillWidth,
    pressed: pressed,
    restingOffset: restingOffset,
    feedbackOffset: feedbackOffset,
    variant: CardVariant.ghost,
    ariaLabel: label,
    padding: EdgeInsets.zero,
    borderRadius: radius,
    border: false,
    href: id == null ? null : '#/$id',
    onNavigate: id == null ? null : (_) => action(),
    onTap: id == null ? action : null,
    child: child,
  );

  Widget rule({bool vertical = false, double? length}) {
    if (!ascii) {
      return Container(
        width: vertical ? stroke : null,
        height: vertical ? length : stroke,
        color: Color(line),
      );
    }
    if (!vertical) return asciiRule(css, height: 1);
    final rows = ((length ?? height) / (16 * bounds.textScale)).floor();
    return SizedBox(
      width: 9.64 * bounds.textScale,
      height: length,
      child: Text(
        List.filled(rows, '┊').join('\n'),
        excludeSemantics: true,
        selectable: false,
        whiteSpace: WhiteSpace.pre,
        overflow: TextOverflow.clip,
        style: TextStyle(
          fontFamily: css.bodyFont,
          fontSize: 16,
          height: 1,
          color: asciiRuleColor(css),
        ),
      ),
    );
  }

  Widget build() {
    final browsing = drawer && state.current.browse;
    final picking = state.paletteMenu != null;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _region(readerToolbar, toolbar()),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!drawer)
                _region(
                  readerSidebar,
                  SizedBox(width: panel, child: sidebar(height, false)),
                ),
              Expanded(
                key: ValueKey(state.reopens),
                child: _covered(reader(), browsing),
              ),
            ],
          ),
        ),
      ],
    );
    final layers = <Widget>[
      if (browsing) ...[
        Positioned(
          top: top,
          bottom: 0,
          left: 0,
          right: 0,
          child: _covered(
            OnGesture.press(
              action: state.toggleBrowse,
              child: Container(color: const Color(0x66000000)),
            ),
            true,
          ),
        ),
        Positioned(
          top: top,
          left: classic ? inset : 0,
          width: math.min(width * .92, classic ? 240.0 : 352.0),
          child: _covered(sidebar(height, true), picking),
        ),
      ],
      if (picking) ...[
        Positioned.fill(
          child: _covered(
            OnGesture.press(
              action: state.dismissPicker,
              child: Container(color: const Color(0x01000000)),
            ),
            true,
          ),
        ),
        Positioned(
          top: top,
          right: menuRight(state.paletteMenu!),
          // Allow long names to use the drawer width at larger text sizes.
          width: math.min(
            220 * math.max(1.0, bounds.textScale),
            width - menuRight(state.paletteMenu!) - 12,
          ),
          child: menu(),
        ),
      ],
    ];
    return Container(
      color: Color(css.background),
      padding: EdgeInsets.symmetric(horizontal: outer),
      child: PlatformSlot(readerFrame, (
        body: content,
        layers: layers,
        themeLabel: state.style.name,
        paletteLabel: state.style.label,
        picker: switch (state.paletteMenu) {
          null => null,
          true => 'Palette',
          false => 'Reader theme',
        },
        dismissPicker: state.dismissPicker,
        dismissDrawer: browsing ? state.toggleBrowse : null,
        page: state.current.id,
        reopens: state.reopens,
        top: top,
        outer: outer,
        reserveScrollbar: viewportWidth > width,
        stylesheet: css.id,
        tokens: css.tokens,
        controlBorder: css.controlBorder,
        canvas: css.canvas,
        canvasBorder: css.canvasBorder,
        dark: night,
        trackSection: state.trackSection,
      ), fallback: Stack(children: [content, ...layers])),
    );
  }
}
