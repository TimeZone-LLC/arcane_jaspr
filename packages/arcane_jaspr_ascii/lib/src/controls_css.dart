const controlsCss = r'''
  & .ascii-button {
    display:inline-flex;align-items:center;justify-content:center;gap:.7ch;
    position:relative;min-height:3.25rem;padding:.95rem 2.4ch;max-width:100%;
    background:transparent;color:var(--tone,var(--cyan));--edge:currentColor;
    font:600 1rem/1.35 var(--font-mono);white-space:normal;overflow-wrap:anywhere;text-align:center;
  }
  & .ascii-button[data-size=sm]{font-size:.9rem;min-height:2.75rem;padding:.8rem 2ch}
  & .ascii-button[data-size=lg]{font-size:1.1rem;padding:1.25rem 3ch}
  & .ascii-button:is([data-variant=ghost],[data-variant=link],[data-variant=secondary]){
    min-height:44px;color:var(--foreground);padding:.45em .65em
  }
  & .ascii-button[data-variant=secondary]::before,& .ascii-kbd::before,& .ascii-badge::before{content:"[" / "";color:var(--violet)}
  & .ascii-button[data-variant=secondary]::after,& .ascii-kbd::after,& .ascii-badge::after{content:"]" / "";color:var(--violet)}
  & .ascii-button:is([data-variant=link],[data-variant=ghost])::before{content:"‹" / "";color:var(--muted-foreground)}
  & .ascii-button:is([data-variant=link],[data-variant=ghost])::after{content:"›" / "";color:var(--muted-foreground)}
  & .ascii-button[data-variant=primary][data-state=idle]:not(:has([data-arcane-semantic-icon]))::after {content:"→" / ""}
  & .ascii-button[data-variant=primary][data-state=idle]:hover:not(:has([data-arcane-semantic-icon]))::after {content:"»" / ""}
  & .ascii-button[data-variant=primary][data-state=idle]:active:not(:has([data-arcane-semantic-icon]))::after {content:"✓" / ""}
  & .ascii-button:hover,& .ascii-button:is([aria-pressed=true],[data-motion-paused=true]){color:var(--violet)}
  & .ascii-button[data-disabled=true]{color:var(--muted-foreground);cursor:not-allowed}
  & .ascii-button[data-disabled=true]>.ascii-edges{--across:var(--dots);--down:var(--vrail);color:var(--muted-foreground);animation:none}
  & .ascii-button[data-state=loading]{cursor:progress;color:var(--amber)}
  & .ascii-button[data-disabled=true][data-state=idle][data-variant=primary]::after{content:"×" / ""}
  & .ascii-button:is([data-variant=ghost],[data-variant=secondary]):is(:hover,:focus-visible,[aria-pressed=true],[data-motion-paused=true])::before{content:"[" / "";color:var(--cyan)}
  & .ascii-button:is([data-variant=ghost],[data-variant=secondary]):is(:hover,:focus-visible,[aria-pressed=true],[data-motion-paused=true])::after{content:"]" / "";color:var(--cyan)}
  & .ascii-button:focus-visible{outline-offset:1px}
  & .ascii-button:not([data-disabled=true]):active{color:var(--green)}
  & :is(.ascii-flexi-cards,.ascii-flexi-cards-simple){width:100%;min-width:0}
  & .ascii-flexi-cards{display:flex;flex-wrap:wrap}
  & .ascii-flexi-cards-simple{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,15rem),1fr))}
  & [data-arcane-surface=flexi-card]{
    position:relative;display:flex;flex-direction:column;gap:.5rem;min-width:0;max-width:100%;
    padding:1.4rem;overflow-wrap:anywhere;--edge:var(--rule)
  }
  & .ascii-flexi-card{
    flex:var(--closed) 1 var(--width-rest,0%);min-width:min(100%,var(--card-min));height:var(--height-rest,auto);
    transition:flex-grow var(--duration) ease-out;
  }
  & .ascii-flexi-card:is(:hover,:focus-within){
    flex-grow:var(--open);flex-basis:var(--width-active,var(--width-rest,0%));height:var(--height-active,var(--height-rest,auto))
  }
  & .ascii-flexi-card-icon{color:var(--amber)}
  & .ascii-flexi-card-title{font-size:1.125rem;line-height:1.35;margin:0}
  & .ascii-flexi-card-title :is(button,a){padding:0;text-align:start;color:var(--cyan)}
  & .ascii-flexi-card-title :is(button,a)::after{content:"";position:absolute;inset:0}
  & .ascii-flexi-card-header,& .ascii-flexi-card-footer{position:relative;z-index:1}
  & .ascii-flexi-card-description{font-size:.9375rem;line-height:1.55;margin:0;color:var(--muted-foreground);flex:1}
  & [data-arcane-surface=flexi-card]:is(:hover,:focus-within)>.ascii-edges{color:var(--violet);--across:var(--dots)}
  & :is(.ascii-top-announcement-bar,.ascii-inline-hero-banner){flex-wrap:wrap;gap:.5rem 1ch!important}
  & :is(.ascii-top-announcement-bar,.ascii-inline-hero-banner)>span{flex:1 1 13ch!important;overflow-wrap:anywhere}
  & :is(.ascii-top-announcement-bar,.ascii-inline-hero-banner)>button{width:44px;min-height:44px}
  & :is(.ascii-top-announcement-bar,.ascii-inline-hero-banner)>button::before{content:"[" / "";color:var(--coral)}
  & :is(.ascii-top-announcement-bar,.ascii-inline-hero-banner)>button::after{content:"]" / "";color:var(--coral)}
  & .ascii-column{max-width:100%;min-width:0}
  & .ascii-input-group{max-width:100%}
  & .ascii-input-group-item:has(input){flex:1;min-width:0}
  & .ascii-input-group-item>div{min-width:0;width:100%}
  & .ascii-input-group-item:has(>.ascii-button){flex:none}
  & .ascii-input-group-item>.ascii-button{padding-inline:1.65ch}
  & .ascii-column:has(>.ascii-spec-row){width:min(100%,26rem);gap:.55rem}
  & .ascii-spec-row{gap:1ch;width:100%;overflow-wrap:anywhere}
  & .ascii-spec-row::after{content:var(--dots) / "";color:var(--rule);flex:1;min-width:0;overflow:hidden;white-space:pre}
  & .ascii-spec-row-value{order:1}
  & .ascii-card,& .ascii-alert,& .ascii-toast{position:relative;padding:1.6rem;min-width:0;max-width:100%;background:var(--background);color:var(--foreground)}
  & .ascii-card>.ascii-edges{--tl:"╭";--tr:"╮";--bl:"╰";--br:"╯"}
  & .ascii-card:is([data-variant=ghost],[data-variant=flat])>.ascii-edges,& .ascii-card .ascii-card>.ascii-edges{--across:"";--down:""}
  & :is(.ascii-alert,.ascii-toast){display:flex;align-items:flex-start;gap:1rem;--edge:var(--tone,var(--amber))}
  & :is(.ascii-alert-icon,.ascii-alert-title,.ascii-toast-title){color:var(--tone,var(--cyan));font-weight:bold}
  & :is(.ascii-alert-content,.ascii-toast-content){flex:1;overflow-wrap:anywhere}
  & :is(.ascii-dialog-overlay,.ascii-command-overlay,.ascii-drawer-overlay,.ascii-sheet-overlay){position:fixed;inset:0;z-index:1000;display:flex;align-items:center;justify-content:center;padding:1rem;background:color-mix(in srgb,var(--background) 90%,transparent)}
  & [hidden]{display:none!important}
  & :is(.ascii-dialog,.ascii-command-dialog,.ascii-sheet,.ascii-drawer,.ascii-popover,.ascii-select-dropdown,.ascii-floating-content,.ascii-time-picker-dropdown,.ascii-date-picker-dropdown){
    color:var(--foreground);background:var(--background)!important;padding:1.5rem;max-height:90dvh;overflow:auto;max-width:100%
  }
  & .ascii-dialog-close{position:absolute;right:1rem;top:1rem;width:44px;height:44px;color:var(--coral)}
  & .ascii-dialog-title::before,& .ascii-scaffold .arcane-scaffold-title::before {content:"✦ " / "";color:var(--amber)}
  & .ascii-button[data-variant=outline]>.ascii-edges{--tl:"╭";--tr:"╮";--bl:"╰";--br:"╯";color:var(--violet)}
  & .ascii-card:not([data-variant=flat],[data-variant=ghost])>.ascii-edges>.ascii-north::before{content:"╭─ ✦ " var(--across)}
  & .ascii-card>.ascii-edges>.ascii-south::after{content:"─╯"}
  & .ascii-dialog-title{padding-right:2rem;overflow-wrap:anywhere}
  & .ascii-dialog-close::before{content:"[" / ""}
  & .ascii-dialog-close::after{content:"]" / ""}
  & .ascii-dialog>.ascii-edges>.ascii-north::before{content:"╔═╡ ◆ ╞" var(--across)}
  & .ascii-dialog-actions{flex-wrap:wrap;gap:.75rem}
  & .ascii-dialog-actions>.ascii-button{min-height:44px}
  @media(max-width:30rem){
    & .ascii-dialog{padding:1.25rem!important;overflow-wrap:anywhere}
    & .ascii-dialog-close{top:.5rem;right:.5rem}
    & .ascii-dialog-actions>.ascii-button{padding-inline:1.5ch}
  }
  & .ascii-command-dialog{width:min(36rem,100%);counter-reset:entry}
  & .ascii-command-item{display:flex;align-items:center;gap:1ch;padding:.5em;counter-increment:entry}
  & .ascii-command-item::before{content:counter(entry,decimal-leading-zero) / "";color:var(--amber)}
  & .ascii-command-group-heading{color:var(--violet);padding-top:.6rem}
  & .ascii-command-list{max-height:50dvh;overflow:auto}
  & :is(.ascii-dropdown-item,.ascii-select-option,.ascii-time-picker-option,.ascii-command-item):is(:hover,[aria-selected=true],[data-selected=true],[data-highlighted]){color:var(--violet)!important;text-decoration:underline;text-underline-offset:.28em}
  & .ascii-textarea{resize:vertical}
  & .ascii-field{padding:0 .9rem;--edge:var(--muted-foreground)}
  & .ascii-field:not(:focus-within)>.ascii-edges{--across:var(--dots);--down:var(--vrail)}
  & .ascii-field>.ascii-edges>.ascii-north::before{content:var(--tl) "─┬" var(--across)}
  & .ascii-field:focus-within>.ascii-edges>.ascii-north::before{content:"╔═╤" var(--across)}
  & .ascii-field:has(:is([aria-invalid=true],[data-error=true]))>.ascii-edges{color:var(--coral)}
  & .ascii-field:has(:is([aria-invalid=true],[data-error=true]))>.ascii-edges>.ascii-north::before{content:var(--tl) "─ ! " var(--across)}
  & .ascii-field:has(:disabled){cursor:not-allowed}
  & .ascii-field:has(:disabled)>.ascii-edges>.ascii-north::before{content:"┌─ × " var(--across)}
  & :is(.ascii-text-input,.ascii-textarea)::placeholder{color:var(--muted-foreground);opacity:1}
  & :is(.ascii-select-trigger,.ascii-date-picker-trigger,.ascii-time-picker-trigger,.arcane-native-select-shell):is(:hover,:focus-within)::before{content:"›";color:var(--violet)}
  & .ascii-select-trigger[aria-expanded=true]::before{content:"⌄";color:var(--violet)}
  & :is(.ascii-text-input,.ascii-textarea,.ascii-command-input,.ascii-select-search input,.arcane-select){
    min-width:0;width:100%;min-height:3.2rem;padding:.8rem .4rem;color:var(--foreground);
    caret-color:var(--cyan);font:1rem/1.5 var(--font-mono)!important;background:var(--background)
  }
  & .ascii-field>:is(.ascii-text-input,.ascii-textarea):focus-visible{outline:none!important}
  & .ascii-field:focus-within>.ascii-edges{color:var(--violet)}
  & :is(.ascii-text-input-container,.ascii-select-trigger,.ascii-toggle-wrapper,.ascii-radio-option,.ascii-radio-card,.ascii-radio-button,.ascii-select-option){
    display:flex;gap:1ch;align-items:center;min-width:0;min-height:44px;cursor:pointer
  }
  & :is(.ascii-text-input-container,.ascii-select-trigger,.arcane-native-select-shell,.ascii-date-picker-trigger,.ascii-time-picker-trigger,.ascii-otp-digit,.ascii-select-search){position:relative;padding-inline:1.25ch}
  & :is(.ascii-text-input-container,.ascii-select-trigger,.arcane-native-select-shell,.ascii-date-picker-trigger,.ascii-time-picker-trigger,.ascii-select-search)::before,
  & :is(.ascii-text-input-container,.ascii-select-trigger,.arcane-native-select-shell,.ascii-date-picker-trigger,.ascii-time-picker-trigger,.ascii-select-search)::after{
    position:absolute;top:50%;transform:translateY(-50%);color:var(--cyan);font-size:1.35rem;pointer-events:none
  }
  & :is(.ascii-text-input-container,.ascii-select-trigger,.arcane-native-select-shell,.ascii-date-picker-trigger,.ascii-time-picker-trigger,.ascii-select-search)::before{left:0;content:"[" / ""}
  & :is(.ascii-text-input-container,.ascii-select-trigger,.arcane-native-select-shell,.ascii-date-picker-trigger,.ascii-time-picker-trigger,.ascii-select-search)::after{right:0;content:"]" / ""}
  & .ascii-select-trigger{justify-content:space-between;width:100%}
  & :is(.ascii-select-dropdown,.ascii-popover){z-index:1050;min-width:min(14rem,90vw)}
  & .ascii-select-option{padding:.35rem .75rem}
  & .arcane-select{padding-inline:1ch 3ch!important;width:100%}
  & option{color:var(--foreground);background:var(--background)}
  & .ascii-textarea{padding:1ch!important}
  & .ascii-otp-digits{display:flex;gap:.5ch;max-width:100%}
  & .ascii-otp-digit{min-width:0;width:2.5ch;min-height:44px;padding:0;text-align:center;color:var(--cyan);text-decoration:underline}
  & .ascii-checkbox-wrapper{cursor:pointer;min-height:44px!important}
  & .ascii-checkbox-box,& .ascii-toggle-switch,& .ascii-radio-mark{white-space:pre;line-height:1.5;color:var(--cyan);user-select:none}
  & .ascii-checkbox-box::before{content:"[ ]" / ""}
  & .ascii-checkbox-box[aria-checked=true]::before{content:"[×]" / "";color:var(--green)}
  & .ascii-radio-group-options{display:flex;flex-flow:column wrap}
  & .ascii-radio-group[data-layout=horizontal] .ascii-radio-group-options{flex-direction:row}
  & .ascii-radio-group[data-layout=grid] .ascii-radio-group-options{display:grid}
  & .ascii-radio-control{position:absolute;width:1px;height:1px;opacity:0}
  & .ascii-radio-mark::before{content:"( )" / ""}
  & .ascii-radio-control:checked+.ascii-radio-mark::before{content:"(●)" / "";color:var(--green)}
  & .ascii-radio-control:focus-visible+.ascii-radio-mark{outline:2px solid var(--violet)}
  & .ascii-radio-description{display:block;font-size:.9rem;color:var(--muted-foreground)}
  & .ascii-toggle-switch{min-height:44px;padding:0}
  & .ascii-toggle-thumb::before{content:"(●)────" / ""}
  & .ascii-toggle-switch[aria-checked=true] .ascii-toggle-thumb::before{content:"────(●)" / "";color:var(--green);animation:ascii-slide-on .22s steps(1)}
  & .ascii-checkbox-box[aria-checked=true]::before{animation:ascii-check .18s steps(1)}
  & .ascii-slider-track-container{width:calc(100% - 3.25ch)!important;margin-inline:1.625ch;min-height:44px}
  & .ascii-slider-track,& .ascii-slider-track-fill {position:absolute;overflow:hidden;width:100%;height:1em;line-height:1;color:var(--rule)}
  & .ascii-slider-track::before{content:var(--dots) / ""}
  & .ascii-slider-track-fill{top:0;color:var(--cyan);background:var(--background)}
  & .ascii-slider-track-fill::before{content:var(--meter) / ""}
  & .ascii-slider-thumb{position:absolute;transform:translateX(-50%);height:2.5rem;width:1.4rem;display:grid;place-content:center;color:var(--violet)}
  & .ascii-slider-thumb::before{content:"[◆]" / "";background:var(--background)}
  & .ascii-slider-thumb:hover::before{content:"<◆>" / "";color:var(--green)}
  & .ascii-slider-value{color:var(--cyan)}
  & .ascii-progress,& .ascii-circular-progress{color:var(--tone,var(--cyan));font-variant-numeric:tabular-nums}
  & .ascii-blocks,& .ascii-progress-stream{user-select:none;white-space:pre;position:relative;display:inline-block}
  & .ascii-progress-stream::before{content:"<≋≋≋>" / "";position:absolute;left:6ch;animation:ascii-flow 1.5s steps(12) infinite alternate}
  & .ascii-loading-spinner::before{content:"⠋" / "";animation:ascii-spin 1s steps(1) infinite}
  & .ascii-circular-progress>span{font-size:2em;vertical-align:middle}
  & .ascii-skeleton{overflow:hidden;position:relative;color:var(--rule);line-height:1;word-break:break-all}
  & .ascii-skeleton::before{content:"░░▒▒▓▓▒▒░░▒▒▓▓▒▒░░▒▒▓▓▒▒░░▒▒▓▓▒▒░░▒▒▓▓▒▒░░▒▒▓▓▒▒░░▒▒▓▓▒▒░░▒▒▓▓▒▒░░▒▒▓▓▒▒" / ""}
  & .ascii-skeleton.animate::before{animation:ascii-breathe .95s steps(4) infinite alternate}
  & .ascii-chart{width:100%;min-width:0;display:grid;gap:.55rem;container-type:inline-size}
  & .ascii-chart .ascii-art{font-size:min(1.35rem,5.4cqw);color:var(--violet)}
  & .arcane-chart-row{display:grid;grid-template-columns:minmax(0,1fr) auto minmax(0,1fr);align-items:center;gap:.5ch;font-size:.9375rem;overflow-wrap:anywhere}
  & .arcane-chart-value{text-align:right;color:var(--amber)}
  & .arcane-chart-track{font-size:min(1rem,5cqw);user-select:none}
  & .ascii-avatar{position:relative;display:inline-block;color:var(--violet)}
  & .arcane-avatar-group>div{margin-inline:0!important}
  & [data-arcane-intrinsic-shape=avatar]{background:transparent!important}
  & .ascii-avatar-inner:has(>span)::before,& .ascii-testimonial-card [data-arcane-intrinsic-shape=avatar]::before{content:"(" / "";color:var(--cyan)}
  & .ascii-avatar-inner:has(>span)::after,& .ascii-testimonial-card [data-arcane-intrinsic-shape=avatar]::after{content:")" / "";color:var(--cyan)}
  & .ascii-avatar-status{position:absolute;bottom:0;right:0;color:var(--green);background:var(--background)}
  & .ascii-avatar-status::before,& .ascii-status-indicator:empty::before{content:"●" / ""}
  & .ascii-status-badge{display:inline-flex;align-items:center;gap:.5ch;color:var(--tone,var(--foreground));font-size:.875rem}
  & .ascii-status-badge[data-state=success]{--tone:var(--green)}
  & .ascii-status-badge[data-state=warning]{--tone:var(--amber)}
  & .ascii-status-badge:is([data-state=error],[data-state=destructive]){--tone:var(--coral)}
  & .ascii-status-success .ascii-status-indicator::before{content:"[+]" / ""}
  & .ascii-status-warning .ascii-status-indicator::before{content:"[!]" / ""}
  & .ascii-status-error .ascii-status-indicator::before{content:"[×]" / ""}
  & .ascii-badge-primary{color:var(--cyan)}
  & :is(.ascii-badge,.ascii-kbd){display:inline-flex;gap:.5ch;align-items:center;font-size:.875rem}
  & :is(.ascii-separator,.ascii-divider,.ascii-dropdown-divider,.ascii-sidebar-separator){display:flex;overflow:hidden;white-space:pre;align-items:center;color:var(--rule);user-select:none;min-height:1em;background:transparent!important}
  & :is(.ascii-separator,.ascii-dropdown-divider,.ascii-sidebar-separator)::before,& .ascii-separator-with-label::after{content:var(--hline) / "";flex:1;overflow:hidden}
  & .ascii-separator:not(.ascii-separator-vertical),& .ascii-divider{contain:inline-size;min-width:0;width:100%;max-width:100%}
  & .ascii-separator-vertical{width:1ch!important;word-break:break-all;white-space:normal}
  & .ascii-separator-vertical::before{content:var(--vline) / ""}
  & .ascii-tabs-list,& .ascii-tab-bar,& .ascii-toggle-group,& .ascii-breadcrumbs,& .ascii-empty-state-actions{display:flex;align-items:center;gap:.8ch;flex-wrap:wrap}
  & :is([role=tab],.ascii-toggle-group-item,.ascii-calendar-day){min-height:44px;padding:.35em}
  & :is([role=tab],[role=option],.ascii-toggle-group-item,.ascii-calendar-day,[aria-current=page]):is([aria-selected=true],[aria-pressed=true],[data-state=active],[data-selected=true],[aria-current=page]){color:var(--violet)!important;font-weight:bold}
  & :is([role=tab],.ascii-toggle-group-item,.ascii-calendar-day):is([aria-selected=true],[aria-pressed=true],[data-state=active],[data-selected=true])::before{content:"[" / ""}
  & :is([role=tab],.ascii-toggle-group-item,.ascii-calendar-day):is([aria-selected=true],[aria-pressed=true],[data-state=active],[data-selected=true])::after{content:"]" / ""}
  & .arcane-calendar-header{display:flex;align-items:center;justify-content:space-between}
  & :is(.arcane-calendar-weekdays,.arcane-calendar-grid){display:grid;grid-template-columns:repeat(7,minmax(0,1fr));text-align:center}
  & :is(.arcane-calendar-weekdays,.arcane-calendar-grid):has(.arcane-calendar-weeknum,.arcane-calendar-week-num){grid-template-columns:repeat(8,minmax(0,1fr))}
  & .arcane-calendar--ascii{width:min(100%,24rem);min-width:0;container-type:inline-size}
  & .ascii-calendar-nav-btn{min-width:44px;min-height:44px;color:var(--cyan);font-size:1.15rem}
  & .arcane-calendar-label{font-weight:bold;letter-spacing:.04em;color:var(--foreground)}
  & .arcane-calendar-today-row{display:flex;align-items:center;gap:1ch}
  & .arcane-calendar-today-row::before,& .arcane-calendar-today-row::after{content:var(--dots) / "";color:var(--rule);white-space:pre;overflow:hidden;flex:1;min-width:0}
  & .ascii-calendar-today-btn{font-size:.9rem;color:var(--cyan);min-height:44px}
  & .ascii-calendar-today-btn::before{content:"[ " / ""}
  & .ascii-calendar-today-btn::after{content:" ]" / ""}
  & .arcane-calendar-weekday{font-size:clamp(.75rem,4.6cqw,.9rem);color:var(--muted-foreground);padding-block:.45rem}
  & .ascii-calendar-day{padding:0;min-height:44px;font-size:clamp(.8125rem,4.4cqw,1rem);font-variant-numeric:tabular-nums}
  & .arcane-calendar--ascii button:enabled:hover{color:var(--cyan);text-decoration:underline;text-underline-offset:.35em}
  & .arcane-calendar--ascii button:focus-visible{outline-offset:-2px}
  & .ascii-calendar-day[data-selected=true]::before,& .ascii-calendar-day[data-selected=true]::after{color:var(--cyan)}
  & .arcane-calendar-day-in-range{color:var(--violet);text-decoration:underline dotted}
  & .ascii-calendar-day[data-disabled=true]{text-decoration:line-through;color:var(--muted-foreground)}
  @container(max-width:17rem){
    & .ascii-calendar-day[data-selected=true]{text-decoration:underline;text-underline-offset:.3em}
    & .ascii-calendar-day[data-selected=true]::before,& .ascii-calendar-day[data-selected=true]::after{display:none}
  }
  & .arcane-calendar-day-other-month{color:var(--muted-foreground);opacity:1}
  & [data-today=true]{color:var(--cyan);text-decoration:underline}
  & .ascii-empty-state{text-align:center;padding:1.5rem}
  & .ascii-empty-state-actions{justify-content:center}
  & :is(.ascii-pricing-card,.ascii-cta-card,.ascii-feature-card,.ascii-stat-card,.ascii-icon-card,.ascii-testimonial-card,.ascii-slot-counter-card,.ascii-panel,.ascii-drawer,.ascii-sheet,.ascii-popover,.ascii-select-dropdown){
    padding:1.4rem;min-width:0
  }
  & :is(.ascii-pricing-card,.ascii-cta-card,.ascii-feature-card,.ascii-stat-card,.ascii-icon-card,.ascii-testimonial-card,.ascii-slot-counter-card,.ascii-panel,.ascii-drawer,.ascii-sheet,.ascii-popover,.ascii-select-dropdown)::before,
  & :is(.ascii-pricing-card,.ascii-cta-card,.ascii-feature-card,.ascii-stat-card,.ascii-icon-card,.ascii-testimonial-card,.ascii-slot-counter-card,.ascii-panel,.ascii-drawer,.ascii-sheet,.ascii-popover,.ascii-select-dropdown)::after{
    display:block;content:"╭─ ✦ " var(--hline) / "";white-space:pre;overflow:hidden;color:var(--rule);width:100%;min-width:0;user-select:none
  }
  & :is(.ascii-pricing-card,.ascii-cta-card,.ascii-feature-card,.ascii-stat-card,.ascii-icon-card,.ascii-testimonial-card,.ascii-slot-counter-card,.ascii-panel,.ascii-drawer,.ascii-sheet,.ascii-popover,.ascii-select-dropdown)::after{content:"╰" var(--hline) / ""}
  & .ascii-accordion summary{list-style:none;padding:.85rem 0}
  & .ascii-accordion summary::before{content:"+" / "";color:var(--cyan)}
  & .ascii-accordion details[open]>summary::before{content:"−" / ""}
  & .ascii-accordion .faq-chevron{display:none}
  & .ascii-gallery-tile-title::before,& .ascii-feature-row-icon:empty::before{content:"↳ " / "";color:var(--cyan)}
  & .ascii-floating-arrow{display:none}
  & .ascii-floating-content{max-width:min(24rem,calc(100vw - 2rem));overflow-wrap:anywhere}
  & .ascii-floating-content.ascii-popover{padding:.5rem 1rem}
  & .ascii-tooltip{width:max-content;padding:.4rem .8rem;text-align:center}
  & .ascii-tooltip::before{content:"‹ " / "";color:var(--amber)}
  & .ascii-tooltip::after{content:" ›" / "";color:var(--amber)}
  & .arcane-nav-dropdown-panel{background:var(--background)!important;color:var(--foreground);border:none!important;border-radius:0!important}
  & .arcane-nav-dropdown-panel .arcane-text::before{content:"› " / "";color:var(--cyan)}
  & .ascii-resizable-panel{container-type:inline-size}
  @container(max-width:10rem){
    & .ascii-resizable-panel>.ascii-card{padding:1rem .5rem;font-size:.875rem;overflow-wrap:anywhere}
  }
  & .ascii-resizable-grip::before{content:"⣿" / "";color:var(--cyan)}
  & .ascii-resizable-grip>*{visibility:hidden}
  & .ascii-scroll-rail .ascii-button[data-variant=ghost]{font-size:.875rem;padding-inline:0;gap:.25ch}
  & .ascii-scroll-rail-content{min-width:0;overflow-wrap:anywhere}
  & .ascii-scroll-rail{scrollbar-width:thin;scroll-timeline:--rail block}
  @supports (animation-timeline:scroll()) {
    & .ascii-scroll-rail::before{content:"▐" / "";position:sticky;top:0;float:right;color:var(--violet);animation:ascii-rail linear both;animation-timeline:--rail}
  }
  & :is(.ascii-menubar,.ascii-form-actions,.ascii-otp-digits,.ascii-button-group){display:flex;gap:.6ch;align-items:center;flex-wrap:wrap}
  & :is(.ascii-menubar-item,.ascii-menubar-trigger,.ascii-time-picker-option,.ascii-context-menu-item,.ascii-pagination button,.ascii-toggle-group-item){
    min-height:44px;padding:.4rem .7rem;cursor:pointer
  }
  & :is(.ascii-menubar-trigger,.ascii-time-picker-option,.ascii-context-menu-item,.ascii-pagination button,.ascii-toggle-group-item):is(:hover,[aria-expanded=true]){color:var(--violet)}
  & :is(.ascii-time-picker-trigger,.ascii-date-picker-trigger){display:flex;gap:1ch;align-items:center;min-height:44px}
  & :is(.ascii-time-picker-dropdown,.ascii-date-picker-dropdown){position:absolute;z-index:80;min-width:min(18rem,88vw);padding:1rem}
  & .ascii-time-picker-option[aria-selected=true]{color:var(--green)}
  & :is(.ascii-field-wrapper,.ascii-form-section,.ascii-form){min-width:0}
  & .ascii-form-section legend{color:var(--violet)}
  & .ascii-form-section legend::before{content:"┌─ " / ""}
  & .ascii-gallery-tile-media::before,& .ascii-gallery-tile-media::after{
    content:"╭─" / "";position:absolute;top:.5ch;left:.5ch;color:var(--violet);pointer-events:none;
  }
  & .ascii-gallery-tile-media::after{inset:auto .5ch .5ch auto;content:"─╯" / ""}
  & .ascii-gallery-tile:is(:hover,:focus-visible) .ascii-gallery-tile-media::before{content:"╭✦" / "";color:var(--amber)}
  & .ascii-gallery-tile-footer{color:var(--muted-foreground);font-size:.875rem}
  & .ascii-pagination{flex-wrap:wrap}
  & .ascii-pagination-button[aria-current=page]::before{content:"[" / ""}
  & .ascii-pagination-button[aria-current=page]::after{content:"]" / ""}
  & .ascii-cta-card-button{background:transparent!important;color:var(--cyan)!important}
  & .ascii-cta-card-button:hover{color:var(--violet)!important}
  & .ascii-cta-card-button::before,& .ascii-pricing-card-cta::before{content:"[ " / "";color:var(--cyan)}
  & .ascii-cta-card-button::after,& .ascii-pricing-card-cta::after{content:" → ]" / "";color:var(--cyan)}
  & :is(.ascii-static-table,.ascii-data-table) tbody tr:is(:hover,:focus-within,[aria-selected=true]) td{color:var(--cyan)}
  & :is(.ascii-static-table,.ascii-data-table) tbody tr:is(:hover,:focus-within,[aria-selected=true]) td:first-child{position:relative}
  & :is(.ascii-static-table,.ascii-data-table) tbody tr:is(:hover,:focus-within,[aria-selected=true]) td:first-child::before{content:"›" / "";position:absolute;left:0;color:var(--amber)}
  & .ascii-data-table input[type=checkbox]{appearance:none;width:3ch;min-height:2rem;cursor:pointer;color:var(--cyan)}
  & .ascii-data-table input[type=checkbox]::before{content:"[ ]" / "";white-space:pre}
  & .ascii-data-table input[type=checkbox]:checked::before{content:"[×]" / ""}
  & :is(.ascii-static-table-container,.ascii-data-table-container){overflow:auto;max-width:100%}
  & :is(.ascii-static-table,.ascii-data-table){border-collapse:collapse;width:100%}
  & .ascii-data-table th[style*="--sort"]::after{content:"↕" var(--hline) / "";color:var(--amber)}
  & :is(th,td){text-align:left;padding:.6rem .75rem;background:transparent!important}
  & th{position:relative;color:var(--cyan);padding-bottom:1.25rem}
  & th::after{position:absolute;bottom:0;left:0;right:0;color:var(--rule);content:var(--hline) / "";overflow:hidden;white-space:pre;line-height:1}
  & th+th::after{content:"┼" var(--hline) / ""}
  & :is(th,td)+:is(th,td){position:relative;padding-left:1.5rem!important}
  & :is(th,td)+:is(th,td)::before{content:"│ " / "";color:var(--rule);position:absolute;left:0}
  & th+th::before{content:"│ " / ""}
  & .ascii-scaffold .arcane-scaffold-header{flex-wrap:wrap}
  @media(max-width:500px){& .ascii-card{padding:1.15rem} & .ascii-progress{font-size:.875rem}}
''';
