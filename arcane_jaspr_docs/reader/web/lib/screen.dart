import 'package:arcane_docs/app.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

final _slots = webSlots()
  ..registerLayout(
    readerToolbar,
    (child, render) => dom.header(classes: 'reader-toolbar', [render(child)]),
  )
  ..registerLayout(
    readerSidebar,
    (child, render) => dom.aside(classes: 'reader-sidebar', [render(child)]),
  )
  ..registerLayout(
    readerOutline,
    (child, render) => dom.aside(classes: 'reader-outline', [render(child)]),
  )
  ..registerLayout(readerFrame, (frame, render) => _Document(frame, render));

@client
class Screen extends StatelessComponent {
  const Screen({super.key});
  @override
  Component build(BuildContext context) =>
      ArcaneApp(services: webServices(), slots: _slots, child: const DocsApp());
}

class _Document extends StatefulComponent {
  const _Document(this.frame, this.render);
  final ReaderFrame frame;
  final Component Function(a.Widget) render;

  @override
  State<_Document> createState() => _DocumentState();
}

class _DocumentState extends State<_Document> {
  @override
  void didUpdateComponent(_Document oldComponent) {
    super.didUpdateComponent(oldComponent);
    // Opening the drawer also changes the URL. Only a new article starts at
    // the top. Picking a palette or closing a menu preserves reading position.
    if (component.frame.page != oldComponent.frame.page) {
      context.binding.addPostFrameCallback(() {
        if (mounted) web.document.scrollingElement?.scrollTop = 0;
      });
    }
  }

  @override
  Component build(BuildContext context) {
    final frame = component.frame;
    final render = component.render;
    return dom.div(
      classes: 'reader-document',
      attributes: {'data-stylesheet': frame.stylesheet},
      styles: dom.Styles(
        raw: {
          '--toolbar-height': '${frame.top}px',
          '--outer': '${frame.outer}px',
        },
      ),
      [
        render(frame.body),
        if (frame.layers.isNotEmpty)
          dom.div(classes: 'reader-layers', frame.layers.map(render).toList()),
      ],
    );
  }
}
