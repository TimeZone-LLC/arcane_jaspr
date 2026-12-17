import 'dart:math' as math;

import 'package:arcane_ui/src/runtime.dart';

enum ResizeDirection { horizontal, vertical }

/// Sizes are percentages of the space remaining after the handles.
class ResizablePanelData {
  final Widget child;
  final double? defaultSize, minSize, maxSize;
  final bool collapsible;
  final String? label;
  const ResizablePanelData({
    required this.child,
    this.defaultSize,
    this.minSize,
    this.maxSize,
    this.collapsible = false,
    this.label,
  });
  double get minimum => minSize ?? 0;
  double get maximum => maxSize ?? 100;
}

class ArcaneResizable extends StatefulWidget {
  final List<ResizablePanelData> panels;
  final ResizeDirection direction;
  final double handleSize, height;
  final bool showGrip;
  final ValueChanged<List<double>>? onResize;
  const ArcaneResizable({
    required this.panels,
    this.direction = ResizeDirection.horizontal,
    this.handleSize = 8,
    this.showGrip = true,
    this.height = 320,
    this.onResize,
    super.key,
  }) : assert(height > 0 && height < double.infinity),
       assert(handleSize > 0 && handleSize < double.infinity);

  factory ArcaneResizable.sidebarLayout({
    required Widget sidebar,
    required Widget content,
    double sidebarSize = 25,
    double sidebarMinSize = 15,
    double sidebarMaxSize = 40,
    double height = 320,
    ValueChanged<List<double>>? onResize,
    Key? key,
  }) => ArcaneResizable(
    key: key,
    height: height,
    onResize: onResize,
    panels: [
      ResizablePanelData(
        child: sidebar,
        label: 'Sidebar',
        defaultSize: sidebarSize,
        minSize: sidebarMinSize,
        maxSize: sidebarMaxSize,
      ),
      ResizablePanelData(child: content, label: 'Content'),
    ],
  );

  factory ArcaneResizable.splitView({
    required Widget top,
    required Widget bottom,
    double topSize = 50,
    double topMinSize = 20,
    double topMaxSize = 80,
    double height = 320,
    ValueChanged<List<double>>? onResize,
    Key? key,
  }) => ArcaneResizable(
    key: key,
    height: height,
    onResize: onResize,
    direction: ResizeDirection.vertical,
    panels: [
      ResizablePanelData(
        child: top,
        label: 'Top',
        defaultSize: topSize,
        minSize: topMinSize,
        maxSize: topMaxSize,
      ),
      ResizablePanelData(child: bottom, label: 'Bottom'),
    ],
  );

  /// Distribute leftover space evenly, freezing panels as they hit bounds.
  /// An explicit default is adjusted only after flexible panels run out of room.
  List<double> initialSizes() {
    if (panels.isEmpty) throw ArgumentError('Provide at least one panel.');
    final sizes = <double>[];
    var minTotal = 0.0, maxTotal = 0.0;
    for (final panel in panels) {
      final low = panel.minimum, high = panel.maximum;
      if (!(low >= 0 && low <= high && high <= 100) ||
          panel.defaultSize?.isFinite == false) {
        throw ArgumentError('Expected finite panel bounds between 0 and 100.');
      }
      sizes.add((panel.defaultSize ?? low).clamp(low, high));
      minTotal += low;
      maxTotal += high;
    }
    if (minTotal > 100 + 1e-8 || maxTotal < 100 - 1e-8) {
      throw ArgumentError('Panel limits must allow a total of 100 percent.');
    }
    var remaining = 100.0 - sizes.reduce((a, b) => a + b);
    for (final flexibleOnly in [true, false]) {
      while (remaining.abs() > 1e-8) {
        final free = <int>[
          for (final (i, panel) in panels.indexed)
            if ((!flexibleOnly || panel.defaultSize == null) &&
                (remaining > 0
                    ? sizes[i] < panel.maximum
                    : sizes[i] > panel.minimum))
              i,
        ];
        if (free.isEmpty) break;
        final share = remaining / free.length;
        for (final i in free) {
          final next = (sizes[i] + share).clamp(
            panels[i].minimum,
            panels[i].maximum,
          );
          remaining -= next - sizes[i];
          sizes[i] = next;
        }
      }
    }
    return List.unmodifiable(sizes);
  }

  @override
  State<ArcaneResizable> createState() => _ResizableState();
}

class _ResizableState extends State<ArcaneResizable> {
  late List<double> sizes = widget.initialSizes();
  final restored = <int, double>{};

  @override
  void didUpdateWidget(ArcaneResizable oldWidget) {
    final before = oldWidget.panels, after = widget.panels;
    if (oldWidget.direction != widget.direction ||
        before.length != after.length ||
        after.indexed.any((pair) {
          final (i, panel) = pair;
          final old = before[i];
          return old.minimum != panel.minimum ||
              old.maximum != panel.maximum ||
              old.defaultSize != panel.defaultSize ||
              old.collapsible != panel.collapsible;
        })) {
      sizes = widget.initialSizes();
      restored.clear();
    }
  }

  void resize(int index, double delta) {
    if (!mounted || !delta.isFinite || index < 0 || index + 1 >= sizes.length) {
      return;
    }
    apply(index, _adjusted(widget.panels, sizes, index, delta));
  }

  void apply(int index, double next) {
    if (next == sizes[index]) return;
    final copy = sizes.toList();
    copy[index + 1] = math.max(0, copy[index] + copy[index + 1] - next);
    copy[index] = next;
    setState(() => sizes = List.unmodifiable(copy));
    widget.onResize?.call(sizes);
  }

  void toggle(int index) {
    if (!mounted || index < 0 || index + 1 >= sizes.length) return;
    final first = widget.panels[index].collapsible;
    final target = first ? index : index + 1;
    if (!widget.panels[target].collapsible) return;
    final total = sizes[index] + sizes[index + 1];
    final neighbor = widget.panels[first ? index + 1 : index];
    if (sizes[target] > 0) {
      if (total > neighbor.maximum) return;
      restored[target] = sizes[target];
      apply(index, first ? 0 : total);
    } else {
      final wanted = restored[target] ?? total / 2;
      resize(index, first ? wanted : -wanted);
    }
  }

  @override
  Widget build(BuildContext context) => ResizableLayout(
    config: widget,
    sizes: sizes,
    resize: resize,
    toggle: toggle,
  );
}

(double, double) _limits(
  List<ResizablePanelData> panels,
  List<double> sizes,
  int i,
) {
  final total = sizes[i] + sizes[i + 1];
  return (
    math.max(panels[i].minimum, total - panels[i + 1].maximum),
    math.min(panels[i].maximum, total - panels[i + 1].minimum),
  );
}

/// Hosts supply pointer deltas and keyboard events. The shared state owns
/// allocation, constraints and collapse behavior.
class ResizableLayout extends Widget {
  final ArcaneResizable config;
  final List<double> sizes;
  final void Function(int, double) resize;
  final ValueChanged<int> toggle;
  const ResizableLayout({
    required this.config,
    required this.sizes,
    required this.resize,
    required this.toggle,
    super.key,
  });
  bool get horizontal => config.direction == ResizeDirection.horizontal;
  double get extent => math.max(44, config.handleSize);
  double available(double length) => math.max(
    0,
    length - math.min(extent, length / sizes.length) * (sizes.length - 1),
  );
  String label(int i) => config.panels[i].label ?? 'Panel ${i + 1}';
  bool collapsible(int i) =>
      config.panels[i].collapsible || config.panels[i + 1].collapsible;
  (double, double) limits(int i) {
    final (low, high) = _limits(config.panels, sizes, i);
    return (math.min(low, sizes[i]), math.max(high, sizes[i]));
  }

  double adjusted(int i, double delta) =>
      _adjusted(config.panels, sizes, i, delta);

  void drag(int i, double pixels, double length, {bool rtl = false}) {
    final space = available(length);
    if (space > 0) {
      resize(i, pixels * 100 / space * (horizontal && rtl ? -1 : 1));
    }
  }

  bool keyPress(int i, String key, {bool rtl = false}) {
    final (low, high) = limits(i);
    final delta = switch (key) {
      'Home' => low - sizes[i],
      'End' => high - sizes[i],
      'ArrowUp' when !horizontal => -5.0,
      'ArrowDown' when !horizontal => 5.0,
      'ArrowLeft' when horizontal => rtl ? 5.0 : -5.0,
      'ArrowRight' when horizontal => rtl ? -5.0 : 5.0,
      _ => null,
    };
    if (delta != null) {
      resize(i, delta);
      return true;
    }
    if (key == 'Enter' && collapsible(i)) {
      toggle(i);
      return true;
    }
    return false;
  }
}

double _adjusted(
  List<ResizablePanelData> panels,
  List<double> sizes,
  int i,
  double delta,
) {
  final (low, high) = _limits(panels, sizes, i);
  if (low > high ||
      (delta <= 0 && sizes[i] <= low) ||
      (delta >= 0 && sizes[i] >= high)) {
    return sizes[i];
  }
  return (sizes[i] + delta).clamp(low, high);
}
