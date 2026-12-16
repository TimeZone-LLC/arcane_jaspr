import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr/web.dart' as dom;
import 'package:arcane_lexicon/arcane_lexicon.dart'
    show DefaultKnowledgeBaseRenderers, KnowledgeBaseRenderData;

class AsciiKnowledgeBaseRenderers extends DefaultKnowledgeBaseRenderers {
  const AsciiKnowledgeBaseRenderers() : super(id: 'ascii', prefix: 'ascii');

  @override
  Widget tableOfContents(KnowledgeBaseRenderData data) => dom.nav(
    classes: 'kb-toc-panel ascii-kb-toc-panel',
    attributes: const {'aria-label': 'On this page'},
    [
      Widget.element(
        tag: 'details',
        classes: 'toc ascii-index',
        attributes: const {'open': ''},
        children: [
          const Widget.element(
            tag: 'summary',
            classes: 'toc-title',
            children: [Widget.text('On this page')],
          ),
          dom.div(classes: 'toc-content', [data.toc!.build()]),
        ],
      ),
    ],
  );

  @override
  Widget themeToggle() => dom.div(classes: 'ascii-display-controls', [
    const dom.button(
      classes: 'ascii-motion-toggle',
      attributes: {
        'type': 'button',
        'aria-label': 'Pause motion',
        'hidden': '',
      },
      [],
    ),
    super.themeToggle(),
  ]);
}
