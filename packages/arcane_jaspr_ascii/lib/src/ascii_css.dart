import 'package:arcane_jaspr_ascii/src/controls_css.dart';
import 'package:arcane_jaspr_ascii/src/docs_css.dart';

final asciiCss =
    '''
#arcane-root.arcane-theme-ascii {
  --primary:var(--cyan);--primary-foreground:var(--background);
  --secondary:var(--background);--secondary-foreground:var(--violet);
  --success:var(--green);--warning:var(--amber);--info:var(--cyan);--destructive:var(--coral);
  --accent:var(--background);--accent-foreground:var(--violet);
  --card:var(--background);--card-foreground:var(--foreground);
  --popover:var(--background);--popover-foreground:var(--foreground);
  --muted:var(--background);--muted-foreground:color-mix(in srgb,var(--foreground) 71%,var(--background));
  --rule:color-mix(in srgb,var(--cyan) 56%,var(--background));
  --border:transparent;--input:transparent;--ring:transparent;
  --font-sans:ArcaneMono,Hack,'SFMono-Regular',Consolas,monospace;
  --font-control:var(--font-sans);--font-heading:var(--font-sans);--font-mono:var(--font-sans);
  --shadow-sm:none;--shadow-md:none;--shadow-lg:none;--shadow-xl:none;
  --meter:"${'▮' * 320}";
  --dots:"${'┄' * 360}";
  --vrail:"${'┊' * 360}";
  --hline:"${'─' * 440}";--vline:"${'│' * 360}";
  --heavy-h:"${'═' * 440}";--heavy-v:"${'║' * 360}";
  color:var(--foreground);background:var(--background);font-family:var(--font-sans);
  font-variant-ligatures:none;font-kerning:none;
  & :where(*, *::before, *::after) {
    box-sizing:border-box;box-shadow:none!important;text-shadow:none!important;
    border-color:transparent!important;border-radius:0!important;background-image:none!important;
  }
  & :where(button,input,select,textarea){font:inherit;color:inherit;background:transparent;border:none}
  & :where(a,button,select,summary,[role=button]){cursor:pointer}
  & :where(a,button,summary):hover {color:var(--cyan)}
  & :where(a){color:var(--cyan);text-underline-offset:.25em}
  & :where(:disabled,[data-disabled=true]) {cursor:not-allowed;color:var(--muted-foreground)}
  & :focus-visible {outline:2px solid var(--violet)!important;outline-offset:3px}
  & :where(input,textarea)::placeholder{color:var(--muted-foreground);opacity:1}
  & :where([data-error=true],[data-variant=destructive],[data-variant=error]){--tone:var(--coral)}
  & :where([data-variant=info]){--tone:var(--cyan)}
  & :where([data-variant=success]){--tone:var(--green)}
  & :where([data-variant=warning]){--tone:var(--amber)}
  & :where(.arcane-icon-text){display:inline-grid;place-items:center;min-width:1em;line-height:1;user-select:none}
  & .ascii-frame {position:relative;padding:1.5rem;min-width:0}
  & .ascii-edges {
    --tl:"┌";--tr:"┐";--bl:"└";--br:"┘";--across:var(--hline);--down:var(--vline);
    inset:0;position:absolute;display:block;overflow:hidden;pointer-events:none;user-select:none;
    color:var(--edge,var(--rule));font:normal 16px/1 var(--font-mono);letter-spacing:0;
    direction:ltr;text-align:left;white-space:pre;
  }
  & .ascii-field .ascii-edges{--tl:"┌";--tr:"┐";--bl:"└";--br:"┘"}
  & .ascii-edges > span {position:absolute;display:block;overflow:hidden}
  & :is(.ascii-north,.ascii-south){left:0;right:0;height:1em}
  & .ascii-north {top:0}
  & .ascii-south {bottom:0}
  & :is(.ascii-north,.ascii-south)::before {display:block;margin-right:1ch;overflow:hidden}
  & .ascii-north::before {content:var(--tl) var(--across)}
  & .ascii-south::before {content:var(--bl) var(--across)}
  & :is(.ascii-north,.ascii-south)::after {position:absolute;right:0;top:0}
  & .ascii-north::after {content:var(--tr)}
  & .ascii-south::after {content:var(--br)}
  & :is(.ascii-west,.ascii-east){top:1em;bottom:1em;width:1ch;white-space:normal;word-break:break-all;overflow-wrap:anywhere}
  & .ascii-west {left:0}
  & .ascii-east {right:0}
  & :is(.ascii-west,.ascii-east)::before {content:var(--down)}
  & .ascii-corners {--across:"";--down:"";--tl:"╭";--tr:"╮";--bl:"╰";--br:"╯";color:var(--cyan)}
  & .ascii-button[data-variant=primary]>.ascii-edges{
    --tl:"+";--tr:"+";--bl:"+";--br:"+";--across:var(--dots);--down:var(--vline);
  }
  & .ascii-heavy, & :is(.ascii-button:hover,.ascii-button[aria-pressed=true],.ascii-field:focus-within,.ascii-card.clickable:hover)>.ascii-edges {
    --tl:"╔";--tr:"╗";--bl:"╚";--br:"╝";--across:var(--heavy-h);--down:var(--heavy-v);
    color:var(--tone,var(--violet));
  }
  & .ascii-button:active>.ascii-edges{color:var(--green)}
  & .ascii-button:hover>.ascii-edges>span {animation:ascii-flash .38s steps(5) both}
  & .ascii-button:hover>.ascii-edges>.ascii-east {animation-delay:.08s}
  & .ascii-button:hover>.ascii-edges>.ascii-south {animation-delay:.16s}
  & .ascii-button:hover>.ascii-edges>.ascii-west {animation-delay:.24s}
  & .ascii-edges.ascii-heavy {animation:ascii-trace .36s steps(10)}
  & .ascii-art,& .ascii-grid,& .ascii-heading,& .ascii-divider{
    font:normal 1rem/1 var(--font-mono);letter-spacing:0;user-select:none;pointer-events:none;
    padding:0;margin:0;overflow:hidden;white-space:pre;color:var(--cyan);background:transparent;
  }
  & .ascii-readable{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
  & .ascii-ink-0{color:var(--cyan)}
  & .ascii-ink-1{color:var(--violet)}
  & .ascii-ink-2{color:var(--coral)}
  & .ascii-ink-3{color:var(--amber)}
  & .ascii-ink-4{color:var(--green)}
  & .ascii-ink-5{color:var(--muted-foreground)}
  & .ascii-faint{opacity:.48}
  & .ascii-distant{opacity:.14}
  &.light .ascii-faint{opacity:.66}
  &.light .ascii-distant{opacity:.18}
  &.light .ascii-grid .ascii-ink-5{color:var(--violet)}
  & .ascii-bright{color:var(--foreground)}
  & .ascii-decode [aria-hidden]{user-select:none}
  & .ascii-art{max-width:100%}
  & .ascii-heading:empty{display:none}
  & .ascii-field-art{position:relative;display:grid;place-items:center;min-height:18rem;isolation:isolate;container-type:inline-size}
  & .ascii-grid{position:absolute;inset:0;z-index:-1;container-type:size;contain:strict;font-size:calc(165.9cqw / var(--cols))}
  & .ascii-plane{position:absolute;inset:0;white-space:pre;line-height:calc(100cqh / var(--rows));text-align:left;direction:ltr}
  & .ascii-field-content{text-align:center;width:100%;min-width:0}
  & .ascii-heading {white-space:pre;display:block;container-type:inline-size}
  & .ascii-heading>span{display:block;font-size:min(1.5rem,calc(155cqw / var(--cells)));line-height:.93}
  & .ascii-letter-row{display:block}
  & .ascii-letter-row:last-child{opacity:.62}
  & .ascii-image{container-type:inline-size;display:grid;place-items:center;min-width:0}
  & .ascii-image .ascii-art{font-size:min(1.125rem,calc(164cqw / var(--columns)),calc(65svh / var(--rows)));line-height:1.15;user-select:text;pointer-events:auto;cursor:text}
  & .ascii-signal-plot{display:flex;align-items:center;justify-content:space-around;gap:1.25rem;flex-wrap:wrap;color:var(--muted-foreground);font-size:.875rem}
  & .ascii-signal-plot>div:first-child{flex:1;min-width:min(100%,19rem);container-type:inline-size}
  & .ascii-signal-plot .ascii-art{margin:.65rem 0;font-size:min(1.28rem,calc(160cqw / var(--columns)))}
  & .ascii-signal-plot span{display:block;color:var(--violet);font-size:min(1.28rem,calc(160cqw / var(--columns)))}
  & .ascii-radial .ascii-art{font-size:1rem;color:var(--green)}
  & .ascii-chart .ascii-art{animation:ascii-trace .5s steps(15)}
  & .ascii-button:is(:hover,:focus-visible):not(:disabled) .arcane-icon-text{animation:ascii-hop .4s steps(4)}
  & .ascii-button[data-copy-state=success] .arcane-icon-text{color:var(--green);animation:ascii-verify .35s steps(3)}
  & .ascii-separator:not(.ascii-separator-vertical):hover::before{content:var(--dots) / "";color:var(--cyan);animation:ascii-trace .38s steps(14)}
  & .ascii-page-veil{position:fixed;inset:0;z-index:9999;pointer-events:none;overflow:hidden;white-space:pre;user-select:none;
     color:var(--cyan);background:var(--background);font:normal 18px/1.15 var(--font-mono);animation:ascii-dissolve .19s steps(7) both}
  & .ascii-page-veil[stage=enter]{animation-direction:reverse}
  $controlsCss
  $docsCss
}
@keyframes ascii-dissolve {from{opacity:0;clip-path:inset(0 0 100%)}to{opacity:.95;clip-path:inset(0)}}
@keyframes ascii-hop {25%{transform:translateY(-.2em)}65%{transform:translateY(.06em)}}
@keyframes ascii-verify {from{transform:scale(.45)}75%{transform:scale(1.24)}}
[data-ascii-intensity=gentle] #arcane-root.arcane-theme-ascii :is(.ascii-page-veil,.ascii-decode [aria-hidden]){display:none}
[data-ascii-intensity=gentle] #arcane-root.arcane-theme-ascii .ascii-decode .ascii-readable{position:static;clip-path:none;width:auto;height:auto}
[data-ascii-intensity=gentle] #arcane-root.arcane-theme-ascii *::before,
[data-ascii-intensity=gentle] #arcane-root.arcane-theme-ascii *::after{animation:none!important}
[data-ascii-motion=off] #arcane-root.arcane-theme-ascii .ascii-page-veil{display:none}
@keyframes ascii-slide-on {
  0%{content:"(●)────" / ""}25%{content:"─(●)───" / ""}50%{content:"──(●)──" / ""}75%{content:"───(●)─" / ""}
}
@keyframes ascii-check {0%{content:"[·]" / ""}50%{content:"[+]" / ""}}
@keyframes ascii-signal {
  0%{content:"▁▃▅▇▅▃▁" / ""}
  25%{content:"▃▅▇▅▃▁▁" / ""}
  50%{content:"▅▇▅▃▁▁▃" / ""}
  75%{content:"▃▅▃▁▁▃▅" / ""}
}
@keyframes ascii-spark {
  0%,100%{content:"·" / ""}
  20%,80%{content:"+" / ""}
  40%,60%{content:"✦" / ""}
  50%{content:"✧" / ""}
}
@keyframes ascii-caret {50%{opacity:.25}}
@keyframes ascii-flash {50%{color:var(--amber)}}
@keyframes ascii-trace {from{clip-path:inset(0 100% 0 0)} to{clip-path:inset(0)}}
@keyframes ascii-spin {0%{content:"⠋"}10%{content:"⠙"}20%{content:"⠹"}30%{content:"⠸"}40%{content:"⠼"}50%{content:"⠴"}60%{content:"⠦"}70%{content:"⠧"}80%{content:"⠇"}90%{content:"⠏"}}
@keyframes ascii-flow {from{left:1ch}to{left:calc(100% - 6ch)}}
@keyframes ascii-motif {
  50%{content:var(--pulse,"⠙⠷⣄⡀    +\\A  ⠈⠙⠳⣄   \\A  ·  ⠈⠳⡄ \\A      ⠈⢧⡀\\A   ✦   ⠈⠃") / ""}
}
@keyframes ascii-breathe {from{opacity:.4}to{opacity:1}}
@keyframes ascii-rail {to{top:calc(100% - 1em)}}
[data-ascii-motion=off] #arcane-root.arcane-theme-ascii *,
[data-ascii-motion=off] #arcane-root.arcane-theme-ascii *::before,
[data-ascii-motion=off] #arcane-root.arcane-theme-ascii *::after{animation:none!important;transition:none!important}
[data-ascii-motion=off] #arcane-root.arcane-theme-ascii .ascii-decode .ascii-readable{position:static;clip-path:none;width:auto;height:auto}
[data-ascii-motion=off] #arcane-root.arcane-theme-ascii .ascii-decode [aria-hidden]{display:none}
@media(prefers-reduced-motion:reduce){
  #arcane-root.arcane-theme-ascii *,#arcane-root.arcane-theme-ascii *::before,#arcane-root.arcane-theme-ascii *::after{animation:none!important;transition:none!important}
}
''';
