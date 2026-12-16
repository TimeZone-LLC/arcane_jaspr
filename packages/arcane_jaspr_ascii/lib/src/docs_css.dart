const docsCss = r'''
  /* Keep the reading column and both trees in one terminal, even on wide screens. */
  & .kb-style-slot{color:var(--foreground);font-family:var(--font-mono)}
  & .kb-scaffold{background:var(--background)!important}
  & :is(.kb-content-area,.kb-main-area,.kb-article-panel,.kb-demo-shell,.arcane-demo-panel){min-width:0}
  & :is(.kb-article-panel,.kb-toc-panel,.toc,.toc-content,.toc-content a,.sidebar-tree,.sidebar-section,.sidebar-summary,.sidebar-link,.kb-page-nav-link,.kb-page-metadata,.kb-search-input-wrap,.kb-search-input,.kb-topbar-link,.kb-topbar-github,.kb-theme-toggle,.kb-style-switcher,.kb-stylesheet-select,.kb-palette-select,.kb-footer,.kb-sidebar-footer,.kb-sidebar-panel,.kb-landing-card,.kb-landing-hero,.kb-landing-terminal,.kb-landing-terminal-bar,.kb-landing-band,.kb-landing-list-item,.kb-landing-terminal-dot){
    background:transparent!important;border:0!important;
  }
  & :is(.kb-topbar,.kb-sidebar,.search-results){
    background:var(--background)!important;color:var(--foreground);border:0!important;
  }
  @media(min-width:1025px){
    & .kb-layout-body:has(.ascii-showcase)>.kb-sidebar{display:none}
    & .kb-layout-body:has(.ascii-showcase) .kb-main-area{width:100%;margin:0 auto}
    & .kb-layout-body:not(:has(.kb-landing-page)){max-width:108rem;width:100%;margin-inline:auto}
    & .kb-content-area:not(.kb-landing-content-area){gap:clamp(1rem,2vw,2.25rem);padding-inline:clamp(1rem,2.2vw,2.25rem)}
  }
  & .kb-landing-content-area:has(.ascii-showcase){padding:clamp(.65rem,2vw,2rem);display:block}
  & .kb-landing-page{margin-inline:auto}

  /* Command line and display controls. */
  & .kb-topbar{container-type:inline-size}
  & .kb-topbar-inner{max-width:108rem;margin-inline:auto}
  & .kb-topbar::after,& .kb-footer::before{
    display:block;overflow:hidden;white-space:pre;height:1em;font:normal 1rem/1 var(--font-mono);
    content:var(--dots) / "";color:var(--rule);position:absolute;inset:auto 0 -.5em;pointer-events:none;
  }
  & .kb-footer{position:relative}
  & .kb-footer::before{top:-.5em;bottom:auto}
  & .kb-topbar-right{max-width:100%;min-width:0}
  & .kb-topbar .kb-search{flex:0 1 22rem;min-width:0}
  & .kb-topbar-brand{color:var(--foreground);white-space:nowrap;max-width:none;overflow:visible}
  & .kb-topbar-brand-label{font:normal 1.12rem/1.25 ArcaneCells,var(--font-mono);letter-spacing:.015em;text-transform:uppercase}
  & :is(.kb-topbar-brand-icon,.sidebar-brand-icon,.sidebar-chevron,.copy-code-btn svg,.kb-search-icon svg,.kb-topbar-github svg,.kb-breadcrumbs svg,.kb-page-nav svg,.kb-topbar-github .arcane-icon-text,.kb-search-icon .arcane-icon-text,.kb-sidebar .sidebar-icon,.kb-hamburger .arcane-icon-text){display:none}
  & .kb-topbar-brand::before{content:"✦" / "";color:var(--cyan);font-size:1.5rem;width:1ch;text-align:center;animation:ascii-spark 5s steps(1) infinite}
  & .kb-hamburger::before{content:"[≡]" / "";color:var(--cyan)}
  & .kb-hamburger[aria-expanded=true]::before{content:"[×]" / ""}
  & .kb-topbar-github::before{content:"<↗>" / "";color:var(--cyan)}
  & .kb-search-icon{font-size:1rem}
  & .kb-search-icon::before{content:">_" / "";color:var(--cyan)}
  & .kb-search-input{height:44px;padding-inline:4ch 1ch;color:var(--foreground);font:inherit}
  & .kb-search-input-wrap:focus-within .kb-search-icon::before{animation:ascii-caret .95s steps(2) infinite}
  & .search-results{padding:.75rem}
  & .search-results:not([hidden])::before,& .search-results:not([hidden])::after{display:block;content:var(--hline) / "";overflow:hidden;white-space:pre;color:var(--cyan)}
  & .search-results [role=option]{background:transparent!important}
  & .search-results [role=option][aria-selected=true]{color:var(--cyan)}
  & .kb-style-switcher{align-items:center;gap:.5ch;color:var(--violet);flex-wrap:nowrap}
  & .kb-topbar .kb-style-switcher{flex:none}
  & .kb-style-switcher select{min-width:0;max-width:none;min-height:44px}
  & .kb-style-switcher::before,& .kb-style-switcher::after{content:"⌄" / "";pointer-events:none;margin-left:-2ch;order:1}
  & .kb-style-switcher::after{order:3;color:var(--cyan)}
  & .kb-style-switcher select:is(:hover,:focus-visible){text-decoration:underline;text-underline-offset:.35em}
  & :is(.kb-stylesheet-select,.kb-palette-select){font:inherit;font-size:.9rem;color:var(--violet);padding:0 2ch 0 0;appearance:none;width:14ch}
  @supports(field-sizing:content){& .kb-stylesheet-select{field-sizing:content;width:auto}}
  & .kb-topbar-link{color:var(--foreground);padding:.45em}
  & .kb-topbar-link:is(.active,:hover){color:var(--violet);text-decoration:underline;text-underline-offset:.35em}
  & .ascii-display-controls{display:flex;align-items:center}
  & .kb-palette-select{order:2;color:var(--cyan);width:18ch;padding-inline:1ch 2ch}
  & .kb-style-switcher:has(.kb-palette-select) .kb-stylesheet-select{width:7ch}
  @supports(field-sizing:content){& .kb-topbar .kb-palette-select{field-sizing:content;width:auto}}
  & .kb-sidebar .kb-style-switcher{display:flex;font-size:.875rem}
  & .kb-sidebar .kb-style-switcher .kb-stylesheet-select{flex:0 0 7ch}
  & .kb-sidebar .kb-palette-select{flex:1}
  & .kb-palette-select option{background:var(--background);color:var(--foreground)}
  @container(max-width:65rem){
    & .kb-topbar .kb-search{display:none}
  }
  & .ascii-motion-toggle{width:44px;min-height:44px;color:var(--amber);padding:0}
  & .ascii-motion-toggle::before{content:"Ⅱ" / ""}
  & .ascii-motion-toggle[data-motion-paused=true]::before{content:"▷" / ""}
  & .ascii-motion-toggle:disabled::before{content:"·" / ""}
  & .kb-scaffold:has(.ascii-showcase) .ascii-motion-toggle{display:none}
  & .kb-theme-toggle{color:var(--amber)}
  @container(max-width:72rem){
    & .kb-topbar-inner .kb-topbar-nav{display:none}
    & .kb-topbar-inner .kb-search{width:min(22rem,33cqw)}
  }
  @container(max-width:49rem){
    & .kb-topbar-inner .kb-search{display:none}
    & .kb-topbar-brand{width:auto;gap:.35rem}
    & .kb-topbar-brand-label{
      display:inline;font-size:1rem;position:static;width:auto;height:auto;clip-path:none;clip:auto;overflow:visible;margin:0;
    }
    & .kb-topbar-left{min-width:0}
  }
  @container(max-width:28rem){
    & .kb-topbar-inner{gap:.25rem;padding-inline:.5rem}
    & .kb-topbar-inner :is(.kb-topbar-left,.kb-topbar-right){gap:0}
    & .kb-topbar-inner .kb-topbar-github{display:none}
    & .kb-topbar-inner .kb-topbar-brand-label{font-size:.9rem}
  }

  /* A single tree, with character branches in place of the stock guides. */
  @media(max-width:768px){
    & .kb-sidebar{top:var(--kb-sidebar-stick-top);height:calc(100dvh - var(--kb-sidebar-stick-top));z-index:30}
  }
  & .kb-sidebar::after{
    content:var(--vrail) / "";position:absolute;inset:0 0 0 auto;width:1ch;
    color:var(--rule);word-break:break-all;overflow:hidden;line-height:1;pointer-events:none;
  }
  & .sidebar-nav{padding:1.15rem 1.35rem 1rem 1rem;gap:1rem}
  & .sidebar-tree{padding:0;margin:0 0 0 1.1ch}
  & .sidebar-tree :is(.sidebar-tree,.sidebar-summary){margin-left:1.6ch!important}
  & .sidebar-tree::before,& .sidebar-tree>.sidebar-section::before,& .sidebar-tree-item::before,& .sidebar-tree-item::after{display:none!important}
  & :is(.sidebar-summary,.sidebar-section-header,.sidebar-link){
    display:flex;align-items:center;gap:.8ch;min-height:2rem;padding:.28rem 0!important;
    line-height:1.4;font-size:.875rem;letter-spacing:0;color:var(--foreground);
  }
  & .sidebar-link-label{overflow-wrap:anywhere}
  & :is(.sidebar-summary,.sidebar-section-header){list-style:none;color:var(--violet);font-weight:bold}
  & .sidebar-summary::-webkit-details-marker{display:none}
  & .sidebar-summary::before,& .sidebar-section-header::before{content:"[+]" / "";color:var(--cyan)}
  & .sidebar-details[open]>.sidebar-summary::before{content:"[−]" / ""}
  & .sidebar-section-header::before{content:"[#]" / ""}
  & .sidebar-link::before{content:"├─" / "";color:var(--rule);white-space:pre}
  & .sidebar-tree-item:last-child>.sidebar-link::before{content:"└─" / ""}
  & .sidebar-tree-item>.sidebar-link:is(.active,:hover)::before{content:"└▶" / "";color:var(--cyan)}
  & .sidebar-link:is(.active,:hover),& .sidebar-summary:hover{color:var(--cyan)!important;font-weight:bold}
  & .kb-sidebar-footer-link::before{content:":: " / "";color:var(--violet)}

  /* Index numbers double as the scroll position indicator. */
  & .kb-toc-panel{font-size:.8125rem}
  & .kb-toc-panel .toc{padding:0 .4rem!important}
  & .toc-title,& .arcane-demo-meta,& .arcane-demo-code-label{
    display:flex;align-items:center;gap:1ch;min-width:0;
    color:var(--violet)!important;font-weight:bold;line-height:1.55;
  }
  & .toc-title{font-size:.9rem;margin:0 0 .75rem!important}
  & .toc-title{list-style:none;cursor:pointer}
  & .toc-title::-webkit-details-marker{display:none}
  & .toc-title::before{content:"[+]" / "";color:var(--cyan)}
  & .ascii-index[open]>.toc-title::before{content:"[−]" / ""}
  @media(max-width:64rem){
    & .kb-content-area:not(.kb-landing-content-area){flex-direction:column;gap:.75rem;padding:1rem clamp(.85rem,3vw,1.5rem)}
    & .kb-content-area>.kb-article-panel{width:100%;flex:none}
    & .kb-content-area>.kb-toc-panel{
      display:block;position:static;order:-1;flex:none;max-height:none;width:100%;max-width:none;overflow:visible;
    }
    & .kb-toc-panel .toc{padding:0!important}
    & .ascii-index .toc-title{min-height:44px;margin:0!important}
    & .toc-content li a{min-height:40px}
    & .kb-breadcrumb-list{flex-wrap:wrap;row-gap:.35rem}
    & .kb-breadcrumb-item{max-width:100%}
  }
  & .ascii-index[open] .toc-content{display:block!important}
  & .toc-content ul{counter-reset:topic;list-style:none;padding:0;margin:0}
  & .toc-content li{list-style:none;counter-increment:topic;margin:0;padding-block:0}
  & .toc-content li::before,& .toc-content li::after{content:none}
  & .toc-content li a{
    display:flex;align-items:baseline;gap:.8ch;padding:.38rem 0;
    font:inherit;line-height:1.45;overflow-wrap:anywhere;color:var(--muted-foreground);
  }
  & .toc-content li a::before{content:counter(topic,decimal-leading-zero) / "";flex:none;color:var(--muted-foreground)}
  & .toc-content li a:is(.toc-active,:hover,:focus-visible){color:var(--cyan)!important}
  & .toc-content li a.toc-active::before{content:"→ " / "";color:var(--cyan);white-space:pre}
  & .kb-breadcrumb-item+.kb-breadcrumb-item::before{content:"/" / "";color:var(--muted-foreground)}
  & .kb-breadcrumb-current{color:var(--amber)}
  & .prose{line-height:1.75;font-size:1rem;overflow-wrap:anywhere;max-width:100%}
  & .prose :is(p,ul,ol){max-width:76ch}
  & .prose :is(h1,h2,h3,h4),& .kb-page-title{letter-spacing:-.035em;line-height:1.25;color:var(--foreground);text-wrap:balance}
  & :is(.prose h1,.kb-page-title,.ascii-study>h2>span:last-of-type.arcane-text){
    font:normal clamp(1.6rem,2.7vw,2.6rem)/1.3 ArcaneCells,var(--font-mono);
    letter-spacing:.02em;text-transform:uppercase;
  }
  & .prose h2::before{content:"## " / "";color:var(--violet);font-size:.7em}
  & .prose h3::before{content:"↳ " / "";color:var(--cyan)}
  & .prose h4::before{content:":: " / "";color:var(--amber)}
  & .prose ul{list-style:none;padding-inline-start:2ch}
  & .prose ul>li::before{content:"+ " / "";white-space:pre;color:var(--cyan);margin-left:-2ch}
  & .prose hr{height:1em;overflow:hidden;border:0;line-height:1}
  & .prose hr::before{content:var(--dots) / "";white-space:pre;color:var(--rule)}
  & .prose blockquote{color:var(--amber);padding:.75rem 1rem;font-style:normal;background:transparent}
  & .prose blockquote::before{content:"╭─ ! " / "";color:var(--amber)}
  & .prose blockquote::after{content:"╰───" / "";color:var(--amber)}
  & .prose :is(table,thead,tbody,tr),& .prose tr:hover{background:transparent!important}
  & .prose table{max-width:100%;width:100%;border-collapse:collapse}
  & .prose th{padding-bottom:1.35rem}
  & .prose tbody tr:hover td{color:var(--cyan)}
  & :is(.prose pre,.prose code,.hljs,.arcane-demo-code,.arcane-demo-code code,.code-block-wrapper){
    font-family:var(--font-mono);background:transparent!important;color:var(--foreground);max-width:100%;white-space:pre;overflow:auto;
  }
  & .prose :not(pre)>code{color:var(--violet);white-space:normal;padding:0}
  & :is(.hljs-keyword,.hljs-built_in,.hljs-name,.hljs-literal){color:var(--violet)}
  & :is(.hljs-string,.hljs-number){color:var(--green)}
  & .hljs-type{color:var(--cyan)}
  & .hljs-comment{color:var(--muted-foreground)}
  & .code-block-wrapper{position:relative;padding:1rem 0;white-space:normal;overflow:visible}
  & .code-block-wrapper::before,& .code-block-wrapper::after,& .arcane-demo-panel::after{
    display:block;overflow:hidden;white-space:pre;content:"╭─ " var(--hline) / "";color:var(--rule);line-height:1;
  }
  & .code-block-wrapper::after,& .arcane-demo-panel::after{content:"╰" var(--hline) / ""}
  & .code-block-actions{top:.4rem;right:.75rem}
  & .copy-code-btn{width:auto;height:auto;min-height:44px;background:var(--background);color:var(--cyan)}
  & .copy-code-btn::before{content:"[ Copy ]" / ""}
  & .copy-code-btn.copied::before{content:"[ ✓ ]" / ""}
  & .kb-page-nav a{color:var(--cyan)}
  & .kb-page-nav-prev::before{content:"[←]" / ""}
  & .kb-page-nav-next::after{content:"[→]" / ""}
  & :is(.kb-landing-primary,.kb-landing-secondary){color:var(--cyan)!important;background:transparent!important}
  & :is(.kb-landing-primary,.kb-landing-secondary)::before{content:"[ " / ""}
  & :is(.kb-landing-primary,.kb-landing-secondary)::after{content:" ]" / ""}
  & .kb-landing-terminal-dot::before{content:"●" / "";color:var(--amber)}
  & .kb-landing-terminal-dot:first-child::before{color:var(--coral)}
  & .kb-landing-terminal-dot:last-child::before{color:var(--green)}
  & .kb-landing-card::before{content:"✦" / "";color:var(--violet)}
  & .kb-landing-list-index{background:transparent!important;color:var(--cyan)}
  & .kb-landing-list-index::before{content:"0" / ""}

  /* Shared by standalone component pages and the interactive laboratory. */
  & :is(.arcane-demo-section-title,.arcane-demo-kicker){display:none}
  & .arcane-demo-meta{font-size:.875rem;margin:0 0 .45rem}
  & .arcane-demo-meta::before{content:"▁▃▅▇▅▃▁" / "";color:var(--green);animation:ascii-signal 2.4s steps(1) infinite}
  & .arcane-demo-widget-meta{color:var(--foreground);overflow-wrap:anywhere}
  & .arcane-demo-meta::after,& .toc-title::after,& .arcane-demo-code-label::after,& .ascii-study>h2::after{
    content:var(--dots) / "";color:var(--rule);font:normal 1rem/1 var(--font-mono);
    white-space:pre;overflow:hidden;flex:1 1 0;min-width:0;pointer-events:none;
  }
  & .ascii-preview{padding:1rem;--edge:var(--rule);container-type:inline-size}
  /* The pattern occupies only the margins of wide previews. */
  @container(min-width:46rem){
    & .ascii-preview:has(:is(.ascii-chart,.ascii-progress,.ascii-slider-track,.ascii-circular-progress)){
      --motif:"        ⣀\A  ⢀⣴⡀  ⣰⠋\A ⣠⠋ ⠙⢦⡴⠃\A ·  ·  ·";
      --pulse:"      ⣀\A     ⣠⠋⢣\A  ⣠⠒⠒⠃  ⠙⠒\A ·  ·  ·";
      --accent-art:var(--green);
    }
    & .ascii-preview:has(:is(.ascii-checkbox-box,.ascii-radio-mark,.ascii-toggle-switch,.ascii-select-trigger,input)){
      --motif:" 1   +  ·\A  0   :\A  ·  1   0\A     ·   :";
      --pulse:" ·   :  0\A  1   ·\A  0  +   :\A     1   ·";
      --accent-art:var(--cyan);
    }
    & .ascii-preview:has(:is(.ascii-calendar-day,.ascii-tabs-list,.ascii-breadcrumbs,.ascii-menubar)){
      --motif:"╭─┬─╮  ·\A │ + ╰──○\A ╰─┼──╮\A   ·  ◇";
      --pulse:"╭─┬─╮  +\A │ · ╰──●\A ╰─┼──╮\A   +  ◆";
      --accent-art:var(--amber);
    }
    & .ascii-preview>.arcane-demo-preview-scope::before,
    & .ascii-preview>.arcane-demo-preview-scope::after{
      position:absolute;display:block;white-space:pre;pointer-events:none;user-select:none;
      font:normal .8rem/1.5 var(--font-mono);color:var(--accent-art,var(--violet));inset:1ch auto auto 1ch;
      --arc:"⠙⠷⣄⡀    ·\A  ⠈⠙⠳⣄   \A  +  ⠈⠳⡄ \A      ⠈⢧⡀\A   ·   ⠈⠃";
      content:var(--motif,var(--arc)) / "";
      opacity:.56;animation:ascii-motif 5s steps(1) infinite,ascii-breathe 4s steps(6) infinite alternate;
    }
    & .ascii-preview>.arcane-demo-preview-scope::after{
      inset:auto 1ch 1ch auto;color:var(--cyan);transform:rotate(180deg);animation-delay:-2.5s,-4s;
    }
  }
  & .ascii-preview>.ascii-edges{--tl:"╭";--tr:"╮";--bl:"╰";--br:"╯";--across:var(--dots);--down:var(--vrail)}
  & .ascii-preview>.ascii-edges>.ascii-east::after{
    content:"✦";position:absolute;top:28%;left:0;color:var(--amber);
    animation:ascii-rail 16s steps(16) infinite alternate;
  }
  & .ascii-preview>.ascii-edges>.ascii-north::before{content:"╭── ✧ " var(--across)}
  & .ascii-preview>.ascii-edges>.ascii-south::before{content:"╰── +" var(--across)}
  & .ascii-preview:focus-within{--edge:var(--violet)}
  & .arcane-demo-preview-scope{background:transparent!important;border:0!important;overflow:auto;min-width:0;max-width:100%;padding:0}
  & .arcane-demo-preview-scope .arcane-box{background:transparent!important}
  & .arcane-demo-preview-scope>.arcane-box>*{max-width:100%;min-width:0}
  & .arcane-demo-preview-scope>.arcane-box:has(>.ascii-button,>.ascii-status-badge,>.ascii-native-select){min-height:11rem!important}
  & [data-ascii-demo=promo] :is(.ascii-top-announcement-bar,.ascii-inline-hero-banner){justify-content:space-between!important}
  @container(max-width:25rem){
    & [data-ascii-demo=promo] :is(.ascii-top-announcement-bar,.ascii-inline-hero-banner)>span{flex-basis:100%!important}
    & [data-ascii-demo=resizable] .ascii-resizable-panel:first-child{flex-basis:40%!important}
  }
  & .arcane-demo-preview-scope .ascii-chart{max-width:28rem}
  & .arcane-demo-preview-scope .ascii-column:has(>.ascii-flexi-cards){width:100%}
  & .arcane-demo-preview-scope .ascii-scroll-rail-content>.ascii-padding-wrapper{padding-inline:.5rem!important}
  & .arcane-demo-preview-scope .ascii-column:has(>.ascii-separator){width:min(100%,24rem)}
  & .arcane-demo-preview-scope .arcane-box:has(>.ascii-column>.ascii-flexi-cards){align-items:stretch}
  & [data-ascii-demo=colors] p.arcane-text{color:var(--swatch,var(--foreground))!important}
  & [data-ascii-demo=colors] p.arcane-text::before{display:block;content:"░▒▓██▓▒░" / "";margin-bottom:.25rem}
  & [data-ascii-demo=colors] p.arcane-text[style*="--primary-foreground"]{--swatch:var(--cyan)}
  & [data-ascii-demo=colors] p.arcane-text[style*="--info-foreground"]{--swatch:var(--violet)}
  & [data-ascii-demo=colors] .arcane-box>.arcane-box>.arcane-box{min-width:9rem!important;text-align:center}
  & [data-ascii-demo=colors] .arcane-box>.arcane-box>.arcane-box::before,& [data-ascii-demo=colors] .arcane-box>.arcane-box>.arcane-box::after{color:var(--rule)}
  & [data-ascii-demo=calendar]>.arcane-box{padding-inline:0!important}
  & [data-ascii-demo=resizable]>.arcane-box{padding-inline:.25rem!important}
  & .arcane-demo-preview-scope>.arcane-box{min-height:14rem!important;padding:1rem!important}
  & .arcane-demo-preview-scope .arcane-box .arcane-box[style*="border:"]{position:relative}
  & .arcane-demo-preview-scope .arcane-box .arcane-box[style*="border:"]::before,
  & .arcane-demo-preview-scope .arcane-box .arcane-box[style*="border:"]::after{
    position:absolute;inset:0 auto auto 0;content:"┌──" / "";color:var(--violet);line-height:1;pointer-events:none;
  }
  & .arcane-demo-preview-scope .arcane-box .arcane-box[style*="border:"]::after{inset:auto 0 0 auto;content:"──┘" / ""}
  & .arcane-demo-code-label{font-size:.86rem;margin:1.25rem 0 0}
  & .arcane-demo-code-label{display:flex;align-items:center;gap:1ch}
  & .arcane-demo-code-label .ascii-button{flex-shrink:0;font-size:.875rem;padding-inline:.35ch}
  & .arcane-demo-code-label .ascii-button:last-child{order:1;flex-shrink:1}
  & .arcane-demo-code-label .ascii-button[aria-expanded]::before{content:"[+]" / "";color:var(--cyan)}
  & .arcane-demo-code-label .ascii-button[aria-expanded=true]::before{content:"[−]" / ""}
  & .arcane-demo-code-label .ascii-button[aria-expanded]::after{content:none}
  & .arcane-demo-code-label:has(.ascii-button)::before{content:"╭─" / ""}
  & .arcane-demo-panel:has(.arcane-demo-code[hidden])::after{display:none}
  & .arcane-demo-panel:has(.arcane-demo-code[hidden]) .arcane-demo-code-label{margin-top:.4rem}
  & .arcane-demo-code-label::before{content:"╭─ </>" / "";color:var(--cyan)}
  & .arcane-demo-code{margin:0!important;padding:.75rem 1.4rem!important}
  & .arcane-demo-code code{font-size:.88rem;line-height:1.6}
  & .arcane-demo-code code[data-lines]{position:relative;padding:0 0 0 4ch;overflow:visible}
  & .arcane-demo-code code[data-lines]::before{
    position:absolute;top:0;left:0;content:attr(data-lines) / "";white-space:pre;
    font:inherit;color:var(--muted-foreground);text-align:right;user-select:none;pointer-events:none;
  }
  & .arcane-demo-panel::after{content:"╰" var(--dots) / ""}
  @media(max-width:600px){
    & .ascii-preview{padding:1rem .7rem}
    & .arcane-demo-preview-scope>.arcane-box{padding:.7rem!important}
    & .arcane-demo-code{padding-inline:.6rem!important}
    & .arcane-demo-meta::before{content:"✦" / "";animation:none}
  }
  & .ascii-showcase{width:100%;line-height:1.55;min-width:0}
  & .ascii-showcase .ascii-observatory{padding:.6rem 1.5rem;--edge:var(--cyan)}
  & .ascii-instruments,& .ascii-showcase .ascii-actions{display:flex;align-items:center;justify-content:space-between;gap:1rem;flex-wrap:wrap}
  & .ascii-instruments{color:var(--muted-foreground);font-size:.8125rem;letter-spacing:.08em;min-height:44px}
  & .ascii-instruments .ascii-actions{gap:0}
  & .ascii-instruments .ascii-button{font-size:.875rem;background:transparent;padding-inline:.4em}
  & .ascii-scenes{display:flex;align-items:center;gap:.55rem;min-width:0;max-width:100%}
  & .ascii-scenes .arcane-select-wrapper{flex-direction:row!important;align-items:center;gap:1.2ch!important;width:auto!important;min-width:0}
  & .ascii-scenes .arcane-select-label{color:var(--muted-foreground)!important;font-size:.82rem!important}
  & .ascii-scenes .arcane-native-select-shell{width:22ch!important;font-size:1rem;min-width:0}
  & .ascii-scenes select{color:var(--cyan)!important;padding:0 2.5ch 0 .4ch!important;font:inherit!important;min-height:44px}
  & .ascii-scenes .ascii-button{min-width:44px;font-size:1rem;gap:.25ch}
  & .ascii-scene-hint{display:flex;gap:2ch;letter-spacing:0}
  & .ascii-scene-hint>:last-child{color:var(--cyan)}
  & .ascii-effects{display:flex;align-items:center;flex-wrap:wrap;column-gap:.25ch}
  & .ascii-effects>span{color:var(--muted-foreground);width:10ch}
  & .ascii-effects .ascii-button{font-size:.9rem;gap:.25ch;padding-inline:.45ch}
  & .ascii-effects .ascii-button[aria-pressed=true]::before{content:"[" / "";color:var(--cyan)}
  & .ascii-effects .ascii-button[aria-pressed=true]::after{content:"]" / "";color:var(--cyan)}
  & .ascii-effects+.ascii-field-art{margin-block:1rem}
  @media(max-width:900px){
    & .ascii-scene-hint{display:none}
    & .ascii-instruments:has(.ascii-scenes){justify-content:center}
    & .ascii-effects>span{width:100%;margin-top:.65rem}
  }
  @media(max-width:520px){
    & .ascii-scenes .arcane-select-label{position:absolute;width:1px;height:1px;clip-path:inset(50%);overflow:hidden}
    & .ascii-scenes{gap:.2rem}
  }
  & .ascii-observatory .ascii-field-art{min-height:clamp(32rem,72svh,52rem)}
  & .ascii-observatory .ascii-field-content{max-width:42rem;padding-block:1rem}
  & .ascii-observatory .ascii-heading>span{font-size:min(1.17rem,calc(150cqw / var(--cells)))}
  & .ascii-observatory .ascii-actions:not(.ascii-instruments *){justify-content:center}
  & .ascii-observatory p{font-size:clamp(.95rem,2vw,1.3rem);letter-spacing:-.035em;margin:1.25rem auto 1.4rem;width:fit-content;background:transparent}
  & .ascii-study,& .kb-landing-page:has(.ascii-showcase) .prose{max-width:60rem;margin:clamp(3rem,7vw,6rem) auto;scroll-margin-top:6rem}
  & .ascii-study>h2,& .kb-landing-page:has(.ascii-showcase) .prose h2{display:flex;gap:1.2ch;font-size:clamp(1.25rem,3vw,1.8rem);align-items:baseline;letter-spacing:-.045em;line-height:1.35;margin-block:0 1.4rem}
  & .ascii-study>h2>span:last-of-type.arcane-text{font-size:clamp(1.2rem,3vw,2rem);min-width:0;overflow-wrap:anywhere}
  & .ascii-study>h2>span:first-child{font-size:.95rem;color:var(--coral);letter-spacing:0}
  & .ascii-study .ascii-actions{justify-content:flex-start;gap:.5rem 1rem;margin-block:1rem}
  & .ascii-study .ascii-actions>.arcane-select-wrapper{flex:1;min-width:12rem}
  & .ascii-pair{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:2rem;align-items:stretch}
  & .ascii-pair>*{min-width:0}
  & .ascii-letter-proof{display:grid;place-items:center;min-height:13rem;container-type:inline-size;margin-top:1rem;color:var(--muted-foreground)}
  & .ascii-letter-proof .ascii-art{
    color:var(--ink);font-size:min(1.72rem,calc(161cqw / var(--advance)));line-height:.91;
    user-select:text;pointer-events:auto;cursor:text
  }
  & .ascii-proof-tools,& .ascii-swatches{display:flex;align-items:center;flex-wrap:wrap;gap:.5rem 1.15rem}
  & .ascii-proof-tools{justify-content:space-between;gap:1ch}
  & .ascii-sample{color:var(--muted-foreground);font-size:1.2rem;white-space:pre-wrap;overflow-wrap:anywhere}
  & .ascii-swatches button{padding:0 .25ch;min-height:44px}
  & .ascii-swatches button::before{content:"░ " / "";white-space:pre}
  & .ascii-swatches button:hover::before{content:"▒ " / ""}
  & .ascii-swatches button[aria-pressed=true]::before{content:"█ " / ""}
  & .ascii-swatches button[aria-pressed=true]{text-decoration:underline;text-underline-offset:.35rem}
  & .ascii-mobile-effects{display:none}
  & .ascii-paint{margin-top:1.5rem;gap:1.25rem 2rem}
  & .ascii-image-study{display:grid;gap:1rem;grid-template-columns:minmax(0,1fr)}
  & .ascii-image-study input[type=file]{font-size:.9rem;max-width:100%;min-width:0}
  & .ascii-image-study ::file-selector-button{color:var(--cyan);border:none;font:inherit;background:transparent;text-decoration:underline;text-underline-offset:.35rem;padding:0 1ch 0 0;min-height:44px;cursor:pointer}
  & .ascii-image-error{color:var(--coral)}
  & .ascii-export{font:normal .85rem/1 var(--font-mono);overflow:auto;white-space:pre;margin-block:.7rem}
  & .ascii-study .ascii-signal-plot{margin-top:2rem}
  & .ascii-study .ascii-caption{margin-block:1rem}
  & .ascii-image-study .ascii-caption{margin:0}
  @media(max-width:520px){
    & .ascii-scenes select{font-size:.85rem!important}
    & .ascii-instruments:first-child{flex-wrap:nowrap}
    & .ascii-instruments:first-child>.ascii-actions{flex-wrap:nowrap}
    & .ascii-instruments:first-child>.arcane-text{white-space:nowrap}
  }
  & #alphabet .ascii-pair{align-items:start}
  & #alphabet .ascii-pair label{font-size:1rem!important;line-height:1.4!important}
  & #alphabet .arcane-select-wrapper{gap:.625rem!important}
  & #alphabet .arcane-select{min-height:3.2rem}
  & [data-ascii-demo=navigation-menu]>.arcane-box{align-items:flex-start!important;padding-top:2rem!important}
  & [data-ascii-demo=hover-card]>.arcane-box{align-items:flex-end!important;padding-bottom:2rem!important}
  & [data-ascii-demo=navigation-menu] .arcane-nav-dropdown-panel{
    left:50%!important;translate:-50% 0;min-width:min(17.5rem,85vw)!important
  }
  & .arcane-demo-feedback{color:var(--green);margin-top:.75rem;overflow-wrap:anywhere}
  & .arcane-demo-feedback::before{content:"↳ " / ""}
  & .ascii-caption{color:var(--muted-foreground);font-size:.94rem}
  & .ascii-console{display:grid;gap:1rem}
  & .ascii-console strong{color:var(--green);overflow-wrap:anywhere}
  & .ascii-console .ascii-button{justify-self:start}
  & .ascii-showcase :is(.arcane-demo-kicker,.arcane-demo-meta,.arcane-demo-section-title){display:none}
  & .ascii-showcase .arcane-demo-code-label{color:var(--violet);margin-top:1rem}
  @media(max-width:720px){
    & .ascii-pair{grid-template-columns:minmax(0,1fr);gap:1rem}
    & .ascii-showcase .ascii-observatory{padding:.5rem}
    & .ascii-instruments{font-size:.72rem;gap:0;letter-spacing:0}
    & .ascii-instruments .ascii-button{font-size:.8rem;padding-inline:.2rem;gap:.2ch}
    & .ascii-observatory .ascii-field-art{min-height:28rem}
    & .ascii-observatory .ascii-actions{gap:.25rem}
    & .ascii-observatory .ascii-button{font-size:.9rem}
    & .ascii-observatory .ascii-field-content .ascii-button{padding-inline:1.2ch;gap:.45ch}
    & .ascii-study{margin-inline:.6rem}
    & #component-lab>.ascii-actions{display:grid;grid-template-columns:minmax(0,1fr) auto;align-items:end;gap:.3rem}
    & #component-lab>.ascii-actions>.arcane-select-wrapper{min-width:0}
    & #component-lab>.ascii-actions .arcane-select-label{font-size:.875rem!important}
    & #component-lab>.ascii-actions .ascii-button{padding-inline:.25em;font-size:.875rem}
    & .ascii-study .ascii-actions{column-gap:.75rem}
    & .ascii-effects{display:none}
    & .ascii-mobile-effects{display:block}
    & .ascii-mobile-effects~.ascii-field-art{min-height:15rem}
    & .ascii-letter-proof{min-height:9rem}
    & .ascii-sample{font-size:.95rem}
    & .ascii-swatches{font-size:.875rem;column-gap:.75rem;row-gap:0}
    & .ascii-proof-tools .ascii-button{font-size:.875rem}
    & :is(.sidebar-link,.sidebar-summary){min-height:44px}
    & .kb-sidebar .kb-style-switcher{padding-inline:1rem}
    & .kb-article-panel,& .kb-content-area{min-width:0}
    & .kb-topbar-inner{padding-inline:.6rem}
    & .kb-article-panel .prose table{display:block;overflow:auto;overflow-wrap:normal}
  }
  @media(max-width:38rem){
    & .prose table:has(td[data-ascii-column]):not(:has(td:not([data-ascii-column]))){
      & thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
      & tbody,& tr{display:block;min-width:0}
      & tr{padding-block:.8rem}
      & tr+tr::before{content:var(--dots) / "";display:block;white-space:pre;overflow:hidden;color:var(--rule);margin-bottom:1rem}
      & td{
        display:block;overflow-wrap:anywhere;position:static;line-height:1.45;
        padding:.25rem 0!important;font-size:.9rem;
      }
      & td::before{
        content:attr(data-ascii-column) " › " / "";display:inline;position:static;
        color:var(--cyan);font-size:.78rem;white-space:pre-wrap;
      }
      & td:first-child::before{content:"✦ " attr(data-ascii-column) " › " / "";color:var(--amber)}
      & td code{word-break:normal;overflow-wrap:anywhere}
    }
  }
''';
