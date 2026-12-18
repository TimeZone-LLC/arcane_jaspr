import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

class SearchResult {
  final String title;
  final String? subtitle, href;
  final VoidCallback? onTap;
  const SearchResult({
    required this.title,
    this.subtitle,
    this.href,
    this.onTap,
  });

  VoidCallback? action(BuildContext context, ValueChanged<Uri>? navigate) =>
      onTap ??
      linkAction(
        context,
        linkDestination(href),
        'the search result',
        navigate: navigate,
      );
}

/// The caller supplies results. Keep the field mounted as results change so
/// typing, focus and composition survive updates from an asynchronous search.
class Search extends StatefulWidget {
  final String placeholder;
  final String? value, label;
  final ValueChanged<String>? onChanged, onSubmitted;
  final ValueChanged<Uri>? onNavigate;
  final List<SearchResult> results;
  final bool showDropdown, showClear, autofocus, disabled;
  const Search({
    this.placeholder = 'Search...',
    this.label,
    this.value,
    this.onChanged,
    this.onSubmitted,
    this.onNavigate,
    this.results = const [],
    this.showDropdown = false,
    this.showClear = true,
    this.autofocus = false,
    this.disabled = false,
    super.key,
  });
  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  String draft = '';
  @override
  void didUpdateWidget(Search oldWidget) {
    if (oldWidget.value != null && widget.value == null) draft = '';
  }

  void change(String value) {
    if (widget.disabled) return;
    if (widget.value == null) setState(() => draft = value);
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final query = w.value ?? draft;
    final readOnly = w.value != null && w.onChanged == null;
    return Collection(
      gap: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextInput(
                type: TextInputType.search,
                label: w.label ?? 'Search',
                placeholder: w.placeholder,
                value: query,
                autofocus: w.autofocus,
                disabled: w.disabled,
                readOnly: readOnly,
                onChanged: change,
                onSubmitted: w.disabled ? null : w.onSubmitted,
                prefix: ArcaneIcon.search(size: IconSize.sm),
                fullWidth: true,
              ),
            ),
            if (w.showClear && query.isNotEmpty)
              Button.ghost(
                icon: ArcaneIcon.x(),
                semanticLabel: 'Clear search',
                size: ButtonSize.icon,
                disabled: w.disabled || readOnly,
                onPressed: () => change(''),
              ),
          ],
        ),
        if (w.showDropdown && w.results.isNotEmpty)
          Card(
            children: [
              for (final result in w.results)
                Button.ghost(
                  label: [result.title, ?result.subtitle].join(' - '),
                  disabled: w.disabled,
                  fullWidth: true,
                  href: result.onTap == null ? result.href : null,
                  onNavigate: w.onNavigate,
                  onPressed: result.onTap,
                ),
            ],
          ),
      ],
    );
  }
}

enum ScrollDirectionVariant { vertical, horizontal, both }

enum ScrollbarVisibilityVariant { always, hover, auto_, hidden }

enum ScrollbarStyleVariant { default_, thin, minimal, custom }

typedef ScrollDirection = ScrollDirectionVariant;
typedef ScrollbarVisibility = ScrollbarVisibilityVariant;
typedef ScrollbarStyle = ScrollbarStyleVariant;

class ArcaneScrollArea extends Widget {
  final Widget child;
  final double? height, width, maxWidth, maxHeight;
  final ScrollDirection direction;
  final ScrollbarVisibility scrollbar;
  final ScrollbarStyle scrollbarStyle;
  final Color? trackColor, thumbColor;
  final double scrollbarSize;
  final EdgeInsets? padding;
  final String? label, scrollPersistenceId;
  const ArcaneScrollArea({
    this.scrollPersistenceId,
    required this.child,
    this.height,
    this.width,
    this.maxHeight,
    this.maxWidth,
    this.direction = ScrollDirection.vertical,
    this.scrollbar = ScrollbarVisibility.hover,
    this.scrollbarStyle = ScrollbarStyle.thin,
    this.trackColor,
    this.thumbColor,
    this.scrollbarSize = 8,
    this.padding,
    this.label,
    super.key,
  }) : assert(scrollbarSize > 0),
       assert(height == null || height > 0),
       assert(width == null || width > 0),
       assert(maxHeight == null || maxHeight > 0),
       assert(maxWidth == null || maxWidth > 0);
  const ArcaneScrollArea.vertical({
    required Widget child,
    required double height,
    double? maxHeight,
    ScrollbarVisibility scrollbar = ScrollbarVisibility.hover,
    ScrollbarStyle scrollbarStyle = ScrollbarStyle.thin,
    Color? thumbColor,
    Color? trackColor,
    EdgeInsets? padding,
    String? label,
    Key? key,
  }) : this(
         child: child,
         height: height,
         maxHeight: maxHeight,
         scrollbar: scrollbar,
         scrollbarStyle: scrollbarStyle,
         thumbColor: thumbColor,
         trackColor: trackColor,
         padding: padding,
         label: label,
         key: key,
       );
  const ArcaneScrollArea.horizontal({
    required Widget child,
    required double width,
    double? maxWidth,
    ScrollbarVisibility scrollbar = ScrollbarVisibility.hover,
    ScrollbarStyle scrollbarStyle = ScrollbarStyle.thin,
    Color? thumbColor,
    Color? trackColor,
    EdgeInsets? padding,
    String? label,
    Key? key,
  }) : this(
         child: child,
         width: width,
         maxWidth: maxWidth,
         direction: ScrollDirection.horizontal,
         scrollbar: scrollbar,
         scrollbarStyle: scrollbarStyle,
         thumbColor: thumbColor,
         trackColor: trackColor,
         padding: padding,
         label: label,
         key: key,
       );
  bool get vertical => direction != ScrollDirection.horizontal;
  bool get horizontal => direction != ScrollDirection.vertical;

  /// Fixed-size panels use the stylesheet frame. Embedded viewports with
  /// custom padding already have a surrounding surface.
  ({int fill, int edge, double border, double radius, double depth})? frame(
    ArcaneTheme theme,
  ) {
    final id = theme.controls?.buttonStyle;
    final palette = theme.colors.roles;
    final comic = id == ButtonStyleId.neucomic;
    if ((!comic && id != ButtonStyleId.neubrutalism) ||
        palette == null ||
        padding != null ||
        (width == null && height == null)) {
      return null;
    }
    final dark = palette.isDark;
    return (
      fill: palette.card,
      edge: comic
          ? (dark ? 0xff111315 : 0xff171717)
          : (dark ? 0xff080808 : 0xff000000),
      border: comic ? 1.0 : 3.0,
      radius: comic ? 3.0 : 0.0,
      depth: comic ? 0.0 : (dark ? 3.0 : 5.0),
    );
  }

  double get thickness => switch (scrollbarStyle) {
    ScrollbarStyle.thin => 6,
    ScrollbarStyle.minimal => 3,
    ScrollbarStyle.default_ => 10,
    ScrollbarStyle.custom => scrollbarSize,
  };
}

class ArcaneVirtualScroll<T> extends StatelessWidget {
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final double itemHeight, height;
  final int overscan;

  /// Initial vertical offset in logical pixels. Change it to move a mounted
  /// list. Rebuilding with the same value preserves interactive scrolling.
  final double scrollTop;

  /// Reports the new offset after scrolling or a change to the scroll bounds.
  /// Applying a supplied scrollTop does not echo it to the caller.
  final ValueChanged<double>? onScroll;
  const ArcaneVirtualScroll({
    required this.items,
    required this.itemBuilder,
    required this.itemHeight,
    required this.height,
    this.overscan = 3,
    this.scrollTop = 0,
    this.onScroll,
    super.key,
  }) : assert(itemHeight > 0 && height > 0 && overscan >= 0);
  @override
  Widget build(BuildContext context) => ListView.builder(
    itemCount: items.length,
    itemExtent: itemHeight,
    height: height,
    overscan: overscan,
    scrollTop: scrollTop,
    onScroll: onScroll,
    itemBuilder: (context, index) => itemBuilder(context, items[index], index),
  );
}

/// Provides document-local navigation without a global key or DOM IDs.
class ScrollTargets extends InheritedWidget {
  final ScrollTargetController controller;
  const ScrollTargets({
    required this.controller,
    required super.child,
    super.key,
  });
  @override
  bool updateShouldNotify(ScrollTargets oldWidget) =>
      controller != oldWidget.controller;
}

class ScrollTargetController {
  final _targets = <String, Set<VoidCallback>>{};
  void reveal(String id) => _targets[id]?.firstOrNull?.call();
}

class ScrollTarget extends StatefulWidget {
  final String id;
  final Widget child;
  const ScrollTarget({required this.id, required this.child, super.key});

  @override
  State<ScrollTarget> createState() => _TargetState();
}

class _TargetState extends State<ScrollTarget> {
  ScrollTargetController? controller;
  String? id;
  void reveal() => context.reveal?.call();
  void detach() {
    final targets = controller?._targets[id];
    if (targets == null) return;
    targets.remove(reveal);
    if (targets.isEmpty) controller!._targets.remove(id);
  }

  @override
  Widget build(BuildContext context) {
    final next = context
        .dependOnInheritedWidgetOfExactType<ScrollTargets>()
        ?.controller;
    if (next != controller || id != widget.id) {
      detach();
      controller = next;
      id = widget.id;
      if (next != null) (next._targets[widget.id] ??= {}).add(reveal);
    }
    return widget.child;
  }

  @override
  void dispose() {
    detach();
    super.dispose();
  }
}
