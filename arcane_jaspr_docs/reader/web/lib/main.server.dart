import 'package:arcane_docs_web/main.server.options.dart';
import 'package:arcane_docs_web/screen.dart';
import 'package:jaspr/server.dart';

void main() {
  Jaspr.initializeApp(options: defaultServerOptions);
  runApp(
    const Document(
      title: 'Arcane Docs · Jaspr & Lexicon',
      lang: 'en',
      head: [
        Component.element(
          tag: 'link',
          attributes: {'rel': 'icon', 'href': 'icon.png'},
        ),
        Component.element(
          tag: 'style',
          children: [
            Component.text('''
body{margin:0}
.arcane-ui .arcane-ui{min-height:0}
.arcane-ui span>a{display:inline!important}
.arcane-ui a:hover{text-decoration:underline!important;text-underline-offset:.18em}
.arcane-ui .scroll-area{overscroll-behavior:contain}
.arcane-ui :is(h1,h2,h3,h4,p){margin:0}
.arcane-ui :is(button,a):focus-visible{outline-offset:-3px}
'''),
          ],
        ),
      ],
      meta: {
        'description': 'Read Arcane Jaspr and Lexicon guides, search the component library and try live Dart examples.',
      },
      body: Component.element(tag: 'main', children: [Screen()]),
    ),
  );
}
