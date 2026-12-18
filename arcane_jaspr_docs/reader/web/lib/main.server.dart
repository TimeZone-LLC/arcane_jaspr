import 'dart:io';

import 'package:arcane_docs_web/main.server.options.dart';
import 'package:arcane_docs_web/screen.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr/dom.dart' show RawText;

void main() {
  Jaspr.initializeApp(options: defaultServerOptions);
  runApp(
    Document(
      title: 'Arcane Docs · Jaspr & Lexicon',
      lang: 'en',
      head: [
        const Component.element(
          tag: 'link',
          attributes: {'rel': 'stylesheet', 'href': 'fonts/faces.css'},
        ),
        if (File('web/fonts/local/preview.css').existsSync())
          const Component.element(
            tag: 'link',
            attributes: {
              'rel': 'stylesheet',
              'href': 'fonts/local/preview.css',
            },
          )
        else
          const Component.element(
            tag: 'link',
            attributes: {'rel': 'stylesheet', 'href': 'fonts/fallback.css'},
          ),
        const Component.element(
          tag: 'link',
          attributes: {'rel': 'icon', 'href': 'icon.png'},
        ),
        const Component.element(
          tag: 'style',
          children: [
            RawText('''
body{margin:0;-webkit-font-smoothing:antialiased}
/* Keep the article in normal document flow, like the original documentation.
   The two navigation columns still have their own scrollbars. */
.reader-document{--pin:var(--toolbar-height);min-height:100dvh}
.reader-document[data-stylesheet=win95]{--pin:3px}
.reader-toolbar{position:sticky;top:0;z-index:50}
[data-stylesheet=win95] .reader-toolbar{position:relative}
.reader-sidebar,.reader-outline{position:sticky;top:var(--pin);flex:none}
.reader-sidebar{z-index:30}
/* ASCII has a transparent preview inside its frame. Composite the glyphs
   together above the outline and below the sticky navigation. */
[data-stylesheet=ascii] [aria-label="Article"] .arcane-ui div:has(>section){
  position:relative;isolation:isolate;z-index:1
}
.reader-document [aria-label="Article"]{
  height:auto!important;min-height:calc(100dvh - var(--toolbar-height));
  overflow:visible!important
}
.reader-document [aria-label="Article"] :not(.scroll-area .scroll-area *){scroll-margin-top:var(--pin)}
.reader-layers{position:fixed;inset:0 var(--outer);z-index:60;pointer-events:none}
.reader-layers>div{pointer-events:auto}
html:has(.reader-layers){overflow:hidden}
.arcane-ui [aria-label="Article"] [style*="display: grid"]{grid-template-columns:minmax(0,1fr)}
.arcane-ui .arcane-ui{min-height:0}
.arcane-ui span>a{display:inline!important}
.arcane-ui [data-arcane-control=card]{min-height:0}
.arcane-ui :is([aria-label="Documentation navigation"],[aria-label="Page contents"],[aria-label="Stylesheets"],[aria-label="Palettes"]){line-height:0}
.arcane-ui [aria-label="Documentation navigation"] button[data-arcane-control=card],
.arcane-ui button[aria-label="On this page"],
.arcane-ui button[aria-label="On this page"]>div>div{width:100%}
.arcane-ui :is([aria-label="Reader theme"],[aria-label="Palette"],[aria-label="ArcaneJaspr"],[aria-label="Example Docs"]){line-height:0!important}
.arcane-ui :is([aria-label="Reader theme"],[aria-label="Palette"],[aria-label="Documentation navigation"]) [style*="justify-items: start"]>div[style*="display: flex"]{width:100%}
.arcane-ui div>a[data-arcane-control=card]>span{display:block!important}
.arcane-ui span>a[data-arcane-control=card]>span{display:inline!important}
.arcane-ui span>a:hover{text-decoration:underline!important;text-underline-offset:.18em}
/* Contain the reader panes. Nested previews must allow scrolling the article
   when their contents fit, including horizontal groups of initials. */
.arcane-ui .scroll-area:not(.scroll-area .scroll-area){overscroll-behavior:contain}
.arcane-ui :is(h1,h2,h3,h4,p){margin:0}
.arcane-ui :is(button,a):focus-visible{outline-offset:-3px}
'''),
          ],
        ),
      ],
      meta: {
        'description': 'Read Arcane Jaspr and Lexicon guides, search the component library and try live Dart examples.',
      },
      body: const Component.element(tag: 'main', children: [Screen()]),
    ),
  );
}
