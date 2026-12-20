import 'dart:io';

import 'package:arcane_docs_web/main.server.options.dart';
import 'package:arcane_docs_web/screen.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr/dom.dart' show RawText;

// The reader runs without the original Win95 package. Keep the four
// 16px scroll button bitmaps aligned with win95_pixel_assets.dart.
const _arrowSvg =
    "data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' "
    "viewBox='0 0 16 16' shape-rendering='crispEdges'%3E%3Cpath";
const String _arrowUp = 'M7 6h1v1H7zM6 7h3v1H6zM5 8h5v1H5zM4 9h7v1H4z';
const String _arrowDown = 'M4 6h7v1H4zM5 7h5v1H5zM6 8h3v1H6zM7 9h1v1H7z';
const String _arrowLeft =
    'M9 4h1v1H9zM8 5h2v1H8zM7 6h3v1H7zM6 7h4v1H6zM7 8h3v1H7zM8 9h2v1H8z'
    'M9 10h1v1H9z';
const String _arrowRight =
    'M6 4h1v1H6zM6 5h2v1H6zM6 6h3v1H6zM6 7h4v1H6zM6 8h3v1H6zM6 9h2v1H6z'
    'M6 10h1v1H6z';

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
.reader-paging{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}
/* Stretch the hover target, anchor and painted face to the same row. */
.reader-paging>div,.reader-paging a,.reader-paging a>div{
  display:grid!important;grid-template-columns:minmax(0,1fr)
}
.reader-paging a>div{align-items:center}
/* Center the text itself in the 44px site links. An inline flex label
   otherwise sits on the first line of the target. */
nav[aria-label=Footer] a>div{display:flex;align-items:center}
nav[aria-label=Footer] a span{display:block}
[data-stylesheet=ascii] nav[aria-label=Footer] a span{text-underline-offset:.25em}
:is([data-stylesheet=neucomic],[data-stylesheet=neubrutalism]) nav[aria-label=Footer] a span{
  text-underline-offset:3px;text-decoration-thickness:2px!important
}
@media(hover:hover){
  nav[aria-label=Footer] a:hover span{text-decoration-line:underline!important}
  .reader-document:not([data-stylesheet=ascii]) nav[aria-label=Footer] a:hover span{
    color:var(--reader-ink)!important
  }
  .reader-document:not(:is([data-stylesheet=ascii],[data-stylesheet=neucomic],[data-stylesheet=neubrutalism]))
    nav[aria-label=Footer] a:hover span{text-underline-offset:.2em}
  .reader-document:is([data-stylesheet=neucomic],[data-stylesheet=neubrutalism]) nav[aria-label=Footer] a:hover{
    background-color:var(--reader-primary)!important;
    & span{color:var(--reader-on-primary)!important;text-decoration-color:var(--reader-line)!important}
  }
}
.reader-toolbar{position:sticky;top:0;z-index:50}
/* The original sites use different form fonts, even when the surrounding
   toolbar uses the same stylesheet. Keep the embedded lab inputs independent. */
.reader-toolbar #docs-search{line-height:normal!important}
[data-site=lexicon] .reader-toolbar #docs-search{line-height:1.6!important}
[data-stylesheet=ascii] .reader-toolbar #docs-search{
  font-size:1rem!important;line-height:1.6!important
}
[data-stylesheet=minimalism] .reader-toolbar #docs-search{font-family:Hack,monospace!important}
[data-site=lexicon][data-stylesheet=minimalism] .reader-toolbar #docs-search{
  font-family:"Geist Mono",monospace!important
}
[data-site=lexicon]:is([data-stylesheet=shadcn],[data-stylesheet=neon]) .reader-toolbar #docs-search{
  font-family:Akzidenz-GroteskPro,sans-serif!important
}
:is([data-stylesheet=neucomic],[data-stylesheet=neubrutalism]) .reader-toolbar #docs-search{
  font-weight:850!important
}
[data-site=lexicon][data-stylesheet=neubrutalism] .reader-toolbar #docs-search{line-height:1.7!important}
/* These originals use the browser's input font (Arial in Chromium,
   system-ui in WebKit). Leave the named typefaces above intact. */
[data-site=jaspr]:is([data-stylesheet=neon],[data-stylesheet=neucomic],[data-stylesheet=neubrutalism]) .reader-toolbar #docs-search{
  font-family:revert!important
}
[data-stylesheet=win95] #docs-search{
  font-family:revert!important;font-size:16.5px!important;line-height:normal!important;
  height:max(18px,1.125rem)!important
}
[data-stylesheet=win95][data-mode=light] #docs-search::placeholder{color:#666}
/* Win95 draws one dotted line around the icon and editor together. The
   shared input's inset focus ring would run through the search text. */
[data-stylesheet=win95] span:has(>span>#docs-search:focus-visible){
  outline:1px dotted currentColor;outline-offset:-1px;
  & #docs-search{outline:none!important}
}
/* The shared layout reserves a centered box. Block links otherwise shrink
   to the text line and leave the bottom of that box outside the target. */
.reader-toolbar a:is([aria-label="ArcaneJaspr"],[aria-label="Example Docs"]),
.reader-toolbar a:is([aria-label="ArcaneJaspr"],[aria-label="Example Docs"])>div{
  height:100%
}
/* Toolbar controls already paint their own hard shadows. A second card
   shadow surrounds the empty space in the row and spills onto its divider. */
.reader-document:is([data-stylesheet=neubrutalism],[data-stylesheet=neucomic])
  :is(.reader-toolbar,.reader-sidebar) [data-arcane-control=card]:not([data-custom-feedback]){
  --control-hover:none;--control-lift:-1px -1px
}
/* The shared font weight enum stops at 900. */
.reader-document:is([data-stylesheet=neubrutalism],[data-stylesheet=neucomic])
  .reader-sidebar a[aria-current=page][data-custom-feedback] span:not([data-arcane-icon]){
  font-weight:950!important
}
.reader-listing{margin:0;overflow-x:auto;box-sizing:border-box}
.reader-listing:focus-visible{outline:2px solid currentColor;outline-offset:-2px}
/* Match the horizontal gutter as well as the thumb. Platform scrollbars
   otherwise add height to every overflowing code block or table in the article. */
.reader-document:not([data-stylesheet=win95]) :is(.reader-listing,.au-scroll-x){
  scrollbar-width:thin;scrollbar-color:var(--reader-primary) transparent
}
.reader-document:is([data-stylesheet=minimalism],[data-stylesheet=shadcn]) :is(.reader-listing,.au-scroll-x){
  scrollbar-color:color-mix(in srgb,var(--reader-border) 72%,transparent) transparent
}
.reader-document:is([data-stylesheet=neucomic],[data-stylesheet=neubrutalism]) :is(.reader-listing,.au-scroll-x){
  scrollbar-color:var(--reader-primary) var(--reader-paper)
}
.reader-listing>span{display:block;width:max-content;min-width:100%}
.reader-listing code{line-height:var(--code-leading)!important}
.reader-document td code.gfm-color_chip::after{content:""}
.reader-listing-frame[data-site=jaspr] button[aria-label="Copy code"] [aria-hidden=true]{font-size:14px!important}
@media(hover:hover){
  .reader-listing-frame[data-site=jaspr] button{opacity:0}
  .reader-listing-frame[data-site=jaspr]:hover button{opacity:.7}
  .reader-listing-frame[data-site=jaspr] button:is(:hover,:focus-visible),
  .reader-listing-frame[data-site=jaspr][data-feedback] button{opacity:1}
}
@media(prefers-reduced-motion:no-preference){
  .reader-listing-frame[data-site=jaspr] button{transition:opacity .15s ease}
}
.reader-skip{
  position:fixed;top:8px;left:8px;z-index:70;transform:translateY(-150%);
  background:Canvas;color:CanvasText;padding:12px 16px;font:600 16px/1.4 system-ui
}
.reader-skip:focus{transform:none;outline:2px solid currentColor}
.reader-boxed-demo{display:contents}
/* Let each pane determine its height from the live card, including
   wrapped lines and the space used by a horizontal scrollbar. */
.reader-boxed-demo[data-layout=resizable] div:has(>[role=separator]){
  height:auto!important;
  &>[role=region]{overflow-wrap:normal}
  &>[role=region]:has(>[data-card-style=ascii]){container-type:inline-size}
  @container(max-width:10rem){
    & [data-card-style=ascii]{
      --ascii-card-padding:1rem .5rem;overflow-wrap:anywhere
    }
    & [data-card-style=ascii]>span:not([data-ascii-frame]){
      font-size:.875rem!important
    }
  }
}
/* Preserve whole words in the short sample labels. The print themes
   allow the last glyphs to use the card or stage inset. */
:is([data-stylesheet=neucomic],[data-stylesheet=neubrutalism]){
  & .reader-boxed-demo[data-layout=alert] [data-alert]>[role]>div{
    overflow-wrap:normal!important
  }
  & .reader-boxed-demo[data-layout=switch] .check{overflow-wrap:normal}
}
/* The original modern panels use the inner preview width. Keep the modal in
   the browser top layer so the preview cannot clip keyboard focus. */
[aria-label=Article] .arcane-ui:has(dialog:is([data-panel-modern],[data-panel-style=neon])){
  container-type:inline-size
}
[aria-label=Article] .arcane-ui dialog[data-panel-modern][data-panel-kind=dialog]{
  width:max(min(100%,12rem),100cqw - 2rem - 2px)!important
}
[aria-label=Article] .arcane-ui dialog[data-panel-modern]:not([data-panel-kind=dialog]){
  max-width:calc(100cqw - 2px)!important
}
[aria-label=Article] .arcane-ui dialog[data-panel-style=neon][data-panel-kind=dialog]{
  width:min(100cqw - 50px,100%)!important
}
@media(min-width:601px){
  [aria-label=Article] .arcane-ui dialog[data-panel-style=neon][data-panel-kind=dialog]{
    width:max-content!important
  }
}
/* On narrow print previews the trigger can use the inset on both sides.
   Keep the actions inside the opened panel free to wrap. */
.reader-document:is([data-stylesheet=neucomic],[data-stylesheet=neubrutalism])
  :is([id^="/jaspr/docs/components/alert-dialog#"],
      [id^="/jaspr/docs/components/drawer#"],
      [id^="/jaspr/docs/components/command#"],
      [id^="/jaspr/docs/components/button#"],
      [id^="/jaspr/docs/components/dialog#"],
      [id^="/jaspr/docs/components/hover-card#"],
      [id^="/jaspr/docs/components/popover#"],
      [id^="/jaspr/docs/components/sheet#"],
      [id^="/jaspr/docs/components/sonner#"],
      [id^="/jaspr/docs/components/tooltip#"]) .arcane-ui section{
  min-width:min-content;
  & button[data-button-style]:not(dialog *){white-space:nowrap}
}
/* Keep File and Edit together. The menu triggers share their preview
   column with a caption, so leave the caption's measure unchanged. */
.reader-document:is([data-stylesheet=neucomic],[data-stylesheet=neubrutalism]){
  & [id^="/jaspr/docs/components/menubar#"] .arcane-ui section{min-width:max-content}
  & [id^="/jaspr/docs/components/context-menu#"] .arcane-ui section button[data-button-style=neubrutalism]{
    padding-inline:clamp(6px,calc(50% - 4rem),24px)!important
  }
  & [id^="/jaspr/docs/components/dropdown-menu#"] .arcane-ui section button[data-button-style]{
    max-width:calc(100% + 8px)!important;white-space:nowrap
  }
  /* Each concept card has 24px padding and a 1px border on both sides.
     Keep the action rows centered without widening the surrounding text. */
  & :is([id^="/jaspr/docs/concepts/aliases#"],
        [id^="/jaspr/docs/concepts/theming#"],
        [id^="/jaspr/docs/concepts/tokens#"]) .arcane-ui section{
    & button[data-button-style],& [data-badge=status]{
      max-width:calc(100% + 50px)!important;flex-shrink:0;white-space:nowrap
    }
  }
}
/* Center the intrinsic sidebar over the preview padding on narrow screens.
   Its navigation width is independent of the article's reading measure. */
[aria-label=Article] .arcane-ui section:has(>nav [data-sidebar-item]){
  width:max-content!important;max-width:calc(100vw - 32px)!important;justify-self:center
}
/* Keep the month label in the original preview column. The week can use
   the stage padding to fit seven 24px days and six 4px gaps. */
.reader-boxed-demo[data-layout=calendar]{
  container-type:inline-size;
  display:grid;grid-template-columns:minmax(0,1fr);justify-items:center;
  --panel-inset:26px;
  &:has([data-calendar=neubrutalism]){--panel-inset:30px}
  &:has([data-calendar=neon]){--panel-inset:0px}
  &>section{min-width:calc(192px + var(--panel-inset))}
  /* Win95 uses 26px days, 1px gaps and a 14px bevel. */
  &:has([data-calendar=win95])>section{min-width:202px}
  & div:has(>button[data-calendar]:not([aria-pressed],[data-calendar=win95],[data-calendar=ascii])){
    width:100%;max-width:max(100px,calc(100cqi - var(--panel-inset)));
    align-self:center;gap:8px!important
  }
}
/* Keep the empty state at least as wide as its action and inner padding. */
.arcane-ui section:has(>.reader-boxed-demo[data-layout=empty]
  button:is([data-button-style=minimalism],[data-button-style=neucomic],[data-button-style=neubrutalism])){
  min-width:min-content
}
.reader-boxed-demo[data-layout=empty]
  button:is([data-button-style=minimalism],[data-button-style=neucomic],[data-button-style=neubrutalism]){
  white-space:nowrap
}
/* Effects and Spacing share a column of full-width actions. Use the
   side padding first, then allow two whole words to stack inside the
   same button height when the original label would cross its border. */
.reader-boxed-demo[data-layout=stretch]{
  & div:has(>button[data-button-style]){container-type:inline-size}
  @container(max-width:14rem){
    & button:is([data-button-style=minimalism],[data-button-style=shadcn],
        [data-button-style=neucomic],[data-button-style=neubrutalism]){
      padding-inline:2px!important;overflow-wrap:normal!important
    }
    & button[data-button-style=neubrutalism]{line-height:1.5!important}
    & button:is([data-button-style=minimalism],[data-button-style=shadcn]){line-height:1.2!important}
  }
  & button[data-button-style=ascii]{padding-block:.45em!important}
}
/* Only the ASCII bar shrinks on phones. The circular indicator keeps
   its full-size glyph on the following row. */
@media(max-width:500px){
  .reader-boxed-demo[data-layout=progress] div:has(>button[data-button-style=ascii])>[role=progressbar]{
    font-size:.875rem!important
  }
}
/* Keep Advance and Restart on one line. At phone widths the printed
   labels can use up to 20px of the 24px preview inset on each side. */
.reader-boxed-demo[data-layout=progress] button:is([data-button-style=neubrutalism],[data-button-style=neucomic]){
  align-self:center;width:100%;
  min-width:min(calc(100% + 40px),10.75rem)!important;
  padding-inline:6px!important
}
/* Single-word specimens may use the card's trailing inset. Keep the
   body copy on its original measure and allow zoomed text to wrap. */
[id^="/jaspr/docs/styles/typography#"] .arcane-ui section :is(h3,h3+p){
  width:max-content;max-width:calc(100% + 24px)
}
.reader-boxed-demo[data-layout=center] h4{overflow-wrap:normal}
[data-stylesheet=minimalism] .reader-boxed-demo[data-layout=center] h4{text-wrap:balance}
/* The styling demo centers actions over both 24px insets. ASCII keeps
   the inset and adds a line of height when the label wraps. */
.reader-boxed-demo[data-layout=center]{
  & button:is([data-button-style=minimalism],[data-button-style=shadcn]){
    flex-shrink:0;max-width:calc(100% + 48px)!important
  }
  & button[data-button-style=ascii][data-arcane-control=primary]{padding-block:.95rem!important}
  & button[data-button-style=ascii][data-arcane-control=secondary]{padding-block:.45em!important}
}
.reader-boxed-demo:is([data-layout=center],[data-layout=empty]) button[data-button-style=neubrutalism]{
  flex-shrink:0;max-width:calc(100% + 36px)!important
}
.reader-boxed-demo[data-layout=center] button[data-button-style=neucomic]{
  flex-shrink:0;max-width:calc(100% + 48px)!important;
  &:first-child{padding-inline:clamp(5px,calc(50% - 2.6rem),17.6px)!important}
}
.reader-boxed-demo[data-layout=center]:has(button[data-button-style=neucomic]) [data-badge=status]{
  min-width:max-content;white-space:nowrap
}
.reader-boxed-demo[data-layout=center] button[data-button-style=neubrutalism]:first-child{
  padding-inline:clamp(2px,calc(50% - 2.625rem),24px)!important
}
.reader-boxed-demo:has(button[data-button-style=neubrutalism]) [data-badge=status]{
  min-width:min(calc(100% + 12px),9.5rem)!important;
  padding-inline-end:clamp(4px,calc(100% - 9.3125rem),12px)!important
}
/* The centered style example can use the card's two 24px insets to
   keep the Live stylesheet label on one line. */
.reader-boxed-demo[data-layout=center]:has(button[data-button-style=neubrutalism]) [data-badge=status]{
  min-width:min(calc(100% + 48px),9.625rem)!important;
  margin-left:clamp(-24px,calc(100% - 8.125rem),0px);
  @media(max-width:340px){padding-inline:2px!important;letter-spacing:normal!important}
}
/* Keep the image button and both chevrons on one line. Only the
   filename should shrink and show an ellipsis in a narrow row. */
button[data-ascii-label]:is([aria-label="Choose image"],[aria-label="Reading image…"]){
  flex-shrink:0
}
:is([data-stylesheet=minimalism],[data-stylesheet=ascii]) [aria-label="Article"]
  :is(h1,h2[id],h3[id],.reader-lexicon-prose h4):not(.reader-landing *),
.reader-ascii-section>:is(h2,h3,h4){text-wrap:balance}
.reader-ascii-section>:is(h2,h3,h4)::before{color:var(--marker-ink)}
.reader-ascii-section>h2::before{content:"## " / "";font-size:.7em}
.reader-ascii-section>h3::before{content:"↳ " / ""}
.reader-ascii-section>h4::before{content:":: " / ""}
.reader-document :has(> .reader-permalink){position:relative}
.reader-permalink{
  position:absolute;left:100%;top:50%;transform:translateY(-50%);
  box-sizing:border-box;width:16px;text-align:right;padding:4px 0;color:inherit;text-decoration:none;
  opacity:0;font-size:16px;line-height:1;font-weight:500
}
.reader-permalink::before{content:"#"}
:hover > .reader-permalink,.reader-permalink:focus-visible{opacity:1}
.reader-permalink:focus-visible{outline:2px solid currentColor}
@media(hover:none){.reader-permalink{opacity:1}}
[data-stylesheet=win95] .reader-toolbar{position:relative}
/* Draw the dotted selection on the painted row, above its blue fill. */
[data-stylesheet=win95] [aria-label="Documentation navigation"] a[aria-current=page]:not(:focus-visible)>div{
  outline:1px dotted #fff;outline-offset:-3px
}
[data-stylesheet=win95][data-mode=dark] [aria-label="Documentation navigation"] a[aria-current=page]:not(:focus-visible)>div{
  outline-color:#8e8e8e
}
/* The link names both spans for screen readers, so aria-hidden cannot
   distinguish the icon from the label. Neon puts them on one baseline.
   Continuation lines start at the icon's left edge, with one space after the glyph. */
[data-stylesheet=neon] [aria-label="Documentation navigation"] a>div>div:has(>div>span[data-arcane-icon]){
  display:block!important;font-size:.8125rem;line-height:1.6;
  &>div{display:inline;padding:0!important}
  & span[data-arcane-icon]{display:inline-block;width:16px;height:16px}
  &>div:first-child::after{content:" "}
}
.reader-sidebar,.reader-outline{position:sticky;top:var(--pin);flex:none}
.reader-sidebar{z-index:30}
/* ASCII has a transparent preview inside its frame. Composite the glyphs
   together above the outline and below the sticky navigation. */
[data-stylesheet=ascii] [aria-label="Article"] .arcane-ui div:has(>section){
  position:relative;isolation:isolate;z-index:1
}
/* Both sites put the footer below the article and its outline. Include
   the footer in the viewport minimum even with the Win95 bevel wrapper. */
.reader-document [aria-label="Article"]{
  height:auto!important;min-height:0;overflow:visible!important
}
.reader-document div:has(>div>div>[aria-label="Article"],>div>div>.reader-classic-panel>[aria-label="Article"]){
  min-height:calc(100dvh - var(--toolbar-height));justify-content:space-between!important
}
.reader-document [aria-label="Article"] :not(.scroll-area .scroll-area *){scroll-margin-top:var(--pin)}
.reader-layers{position:fixed;inset:0 var(--outer);z-index:60;pointer-events:none}
.reader-layers>div{pointer-events:auto}
/* Backdrops dismiss an overlay. A pressed button translation here can
   move the whole backdrop away from a pointer at the viewport edge. */
.reader-layers>div>[role=button]{
  --control-lift:none;--control-push:none;--control-hover:none;
  --control-pressed:none;--control-pressed-filter:none;--control-pressed-opacity:1
}
.reader-layers[data-picker]>div:last-child{top:var(--picker-top)!important}
.reader-layers[data-picker] :is([aria-label="Stylesheets"],[aria-label="Palettes"]){
  max-height:var(--picker-height)!important;overscroll-behavior:contain
}
/* Only the navigation drawer is modal. Opening a toolbar picker must
   preserve the document scrollbar, scroll position and content width. */
html:has(.reader-layers [aria-label="Documentation navigation"]){
  overflow:hidden
}
/* Only keep space that the page was using before the drawer opened.
   Forcing a gutter on a short page would narrow it on open. */
html:has(.reader-document[data-scrollbar] .reader-layers [aria-label="Documentation navigation"]){
  scrollbar-gutter:stable
}
/* With overlay scrollbars, Chromium still lays out the custom Win95
   track but ignores stable when it disappears. Cap the width so a
   browser that already kept the gutter doesn't subtract it twice. */
@supports selector(::-webkit-scrollbar){
  html:has(.reader-document[data-stylesheet=win95][data-scrollbar] .reader-layers [aria-label="Documentation navigation"]){
    max-width:calc(100vw - 16px)
  }
}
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
.reader-document:is([data-stylesheet=neubrutalism],[data-stylesheet=neucomic]) nav[aria-label="Breadcrumb"] a[data-arcane-control=card]>span{
  text-underline-offset:3px;text-decoration-thickness:2px!important
}
@media(hover:hover){
  .reader-document nav[aria-label="Breadcrumb"] a[data-arcane-control=card]:hover>span{
    color:var(--ink)!important;text-decoration-line:underline!important
  }
  .reader-document[data-stylesheet=ascii] nav[aria-label="Breadcrumb"] a[data-arcane-control=card]:hover>span{
    color:var(--accent)!important;text-underline-offset:.25em
  }
  .reader-document:is([data-stylesheet=neubrutalism],[data-stylesheet=neucomic]) nav[aria-label="Breadcrumb"] a[data-arcane-control=card]:hover>span{
    color:black!important;background:var(--accent)
  }
}
.reader-document nav[aria-label="Previous and next page"] a{
  width:100%;box-shadow:none;outline-offset:2px
}
.reader-document a[aria-label="Edit this page"]:hover{text-decoration:underline!important}
@media(hover:hover){
  .reader-document[data-stylesheet=neubrutalism] nav[aria-label="Previous and next page"] a:hover{
    transform:translate(3px,3px)
  }
}
/* Reader navigation keeps the original scroll thumb visible between
   interactions. Component previews retain their own hover behavior. */
[data-stylesheet=neon]{--rail-radius:2px}
[data-stylesheet=shadcn]{--rail-radius:4px}
:is([data-stylesheet=shadcn],[data-stylesheet=minimalism]){
  --rail-thumb:color-mix(in srgb,var(--reader-border) 72%,transparent);
}
:is([data-stylesheet=neucomic],[data-stylesheet=neubrutalism]){
  --rail-size:.55rem;--rail-track:var(--reader-paper);--rail-edge:var(--reader-line);
}
.reader-document:not([data-stylesheet=win95]) .scroll-area:is([aria-label="Documentation navigation"],[aria-label="Page contents"]){
  --rail-color:var(--rail-thumb,var(--reader-primary));
  scrollbar-width:thin;scrollbar-color:var(--rail-color) var(--rail-track,transparent)!important;
  &::-webkit-scrollbar{width:var(--rail-size,.5rem);height:var(--rail-size,.5rem)}
  &::-webkit-scrollbar-track{background:var(--rail-track,transparent)}
  &::-webkit-scrollbar-thumb{
    background:var(--rail-color);border:2px solid var(--rail-edge,transparent);
    border-radius:var(--rail-radius,0);background-clip:padding-box
  }
}
/* The document scrolls on html, outside the themed reader element. */
html:has(.reader-document[data-stylesheet=win95]){
  --high:#fff;--light:#dfdfdf;--shade:#808080;--w95-face:#c0c0c0;--w95-field:#fff;
  --w95-raised:inset -1px -1px #000,inset 1px 1px var(--high),inset -2px -2px var(--shade),inset 2px 2px var(--light);
  --w95-up:url("$_arrowSvg d='$_arrowUp'/%3E%3C/svg%3E");
  --w95-down:url("$_arrowSvg d='$_arrowDown'/%3E%3C/svg%3E");
  --w95-left:url("$_arrowSvg d='$_arrowLeft'/%3E%3C/svg%3E");
  --w95-right:url("$_arrowSvg d='$_arrowRight'/%3E%3C/svg%3E");
}
/* The article and its surrounding frame have two stepped edges. The
   sticky outline covers the outer edge with a single raised line. */
.reader-classic-panel{
  padding:2px;background:var(--w95-face);box-shadow:var(--w95-raised)
}
.reader-document[data-stylesheet=win95] div:has(>.reader-outline){
  box-shadow:var(--w95-raised)
}
.reader-outline .reader-classic-panel{
  box-shadow:inset -1px -1px var(--shade),inset 1px 1px var(--high)
}
html:has(.reader-document[data-stylesheet=win95]),
.reader-document[data-stylesheet=win95] :is(.reader-listing,.au-scroll-x,[aria-label="Documentation navigation"],[aria-label="Page contents"]){
  scrollbar-width:auto;scrollbar-color:auto!important;
  &::-webkit-scrollbar{width:16px;height:16px}
  &::-webkit-scrollbar-track{
    --tile:linear-gradient(45deg,var(--w95-face) 25%,transparent 25% 75%,var(--w95-face) 75%);
    background:var(--tile) 0 0/2px 2px,var(--tile) 1px 1px/2px 2px var(--w95-field);
    border-radius:0
  }
  &::-webkit-scrollbar-thumb,&::-webkit-scrollbar-button{
    background:var(--w95-face);box-shadow:var(--w95-raised);border-radius:0
  }
  &::-webkit-scrollbar-thumb{min-width:20px;min-height:20px}
  &::-webkit-scrollbar-button{
    display:block;width:16px;height:16px;background-repeat:no-repeat;background-size:16px 16px
  }
  &::-webkit-scrollbar-button:vertical:decrement{background-image:var(--w95-up)}
  &::-webkit-scrollbar-button:vertical:increment{background-image:var(--w95-down)}
  &::-webkit-scrollbar-button:horizontal:decrement{background-image:var(--w95-left)}
  &::-webkit-scrollbar-button:horizontal:increment{background-image:var(--w95-right)}
  &::-webkit-scrollbar-button:active{box-shadow:inset 0 0 0 1px var(--shade);background-position:1px 1px}
  &::-webkit-scrollbar-button:start:increment,&::-webkit-scrollbar-button:end:decrement{display:none}
  &::-webkit-scrollbar-corner{background:var(--w95-face);border-radius:0}
}
html:has(.reader-document[data-stylesheet=win95][data-mode=dark]){
  --high:#8e8e8e;--light:#646464;--shade:#1c1c1c;--w95-face:#3a3a3a;--w95-field:#242424;
  --w95-up:url("$_arrowSvg fill='white' d='$_arrowUp'/%3E%3C/svg%3E");
  --w95-down:url("$_arrowSvg fill='white' d='$_arrowDown'/%3E%3C/svg%3E");
  --w95-left:url("$_arrowSvg fill='white' d='$_arrowLeft'/%3E%3C/svg%3E");
  --w95-right:url("$_arrowSvg fill='white' d='$_arrowRight'/%3E%3C/svg%3E")
}
.reader-document[data-stylesheet=win95] nav[aria-label="Previous and next page"] a::after{
  content:"";position:absolute;inset:0;pointer-events:none;
  box-shadow:var(--w95-raised)
}
.reader-document[data-stylesheet=win95] nav[aria-label="Previous and next page"] a:is(:active,[data-arcane-held])::after{
  box-shadow:inset -1px -1px var(--high),inset 1px 1px #000,inset -2px -2px var(--light),inset 2px 2px var(--shade)
}
.reader-landing{display:contents}
[data-stylesheet=shadcn] .reader-landing a span{text-underline-offset:2px}
:is([data-stylesheet=neucomic],[data-stylesheet=neubrutalism]) .reader-landing a span{
  text-underline-offset:3px;text-decoration-thickness:2px!important
}
@media(hover:hover){
  .reader-landing a:hover{opacity:.8!important}
}
.reader-landing a:is(:active,[data-arcane-held]){opacity:.8!important}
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
