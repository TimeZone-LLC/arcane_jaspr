import 'dart:async';

import 'package:arcane_docs/app.dart';
import 'package:arcane_docs_native/reader_fonts.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';

Widget _covered(Widget child, bool covered) => ExcludeFocus(
  excluding: covered,
  child: ExcludeSemantics(excluding: covered, child: child),
);

final readerSlots = nativeSlots()
  // Ascii uses text to draw icons in fixed slots. Keep their brackets and
  // animated logo intact while the adjacent words follow Dynamic Type.
  ..registerLayout(
    readerMark,
    (mark, render) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1,
      child: render(mark),
    ),
  )
  ..registerLayout(
    readerCovered,
    (area, render) => _covered(render(area.child), area.covered),
  )
  ..registerLayout(
    readerTarget,
    (target, render) =>
        _ReaderTarget(expanded: target.expanded, child: render(target.child)),
  )
  ..registerLayout(readerFrame, (frame, render) {
    final picking = frame.picker != null;
    final dismiss = picking ? frame.dismissPicker : frame.dismissDrawer;
    // System Back must consume only the top layer, even at the root route.
    return PopScope(
      canPop: dismiss == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) dismiss?.call();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(
            LogicalKeyboardKey.escape,
            includeRepeats: false,
          ): ?dismiss,
        },
        child: Semantics(
          onDismiss: dismiss,
          child: Stack(
            children: [
              _covered(render(frame.body), picking),
              ...frame.layers.map(render),
            ],
          ),
        ),
      ),
    );
  })
  ..registerLayout(
    readerPaging,
    (links, render) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [for (final link in links) Expanded(child: render(link))],
      ),
    ),
  );

class _ReaderTarget extends StatefulWidget {
  const _ReaderTarget({required this.expanded, required this.child});

  // The selected option has no expanded state. The triggers do.
  final bool? expanded;
  final Widget child;

  @override
  State<_ReaderTarget> createState() => _ReaderTargetState();
}

class _ReaderTargetState extends State<_ReaderTarget> {
  final group = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void initState() {
    super.initState();
    if (widget.expanded != false) _focusControl();
  }

  @override
  void didUpdateWidget(_ReaderTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded != widget.expanded) _focusControl();
  }

  void _focusControl() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Focus the actual button so Enter, Space and arrow navigation work.
      final control = group.traversalDescendants.firstOrNull;
      if (control == null) return;
      control.requestFocus();
      if (widget.expanded == null && control.context != null) {
        Scrollable.ensureVisible(control.context!, alignment: .5);
      }
    });
  }

  @override
  void dispose() {
    group.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: group,
    includeSemantics: false,
    child: Semantics(expanded: widget.expanded, child: widget.child),
  );
}

void main() {
  // Let preferences and layout start while the bundled font aliases load.
  // A restored stylesheet may already need those faces on its first frame.
  final binding = WidgetsFlutterBinding.ensureInitialized()..deferFirstFrame();
  unawaited(loadReaderFonts().whenComplete(binding.allowFirstFrame));
  runApp(
    ArcaneApp(
      restorationScopeId: 'docs',
      services: nativeServices(),
      slots: readerSlots,
      child: const DocsApp(),
    ),
  );
}
