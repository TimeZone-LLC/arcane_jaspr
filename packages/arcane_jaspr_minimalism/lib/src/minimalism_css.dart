const String minimalismCss = r'''
#arcane-root.arcane-theme-minimalism {
  --background: #f2f1ee;
  --foreground: #101014;
  --card: #f9f8f5;
  --card-foreground: #101014;
  --card-hover: #eeede9;
  --popover: #f9f8f5;
  --popover-foreground: #101014;
  --primary: #101014;
  --primary-foreground: #ffffff;
  --secondary: #e8e7e3;
  --secondary-foreground: #35343a;
  --muted: #e8e7e3;
  --muted-foreground: #66635f;
  --accent: #e3e1dc;
  --accent-foreground: #101014;
  --border: #d3d0c9;
  --input: #84817c;
  --ring: #101014;
  --background-rgb: 242, 241, 238;
  --foreground-rgb: 16, 16, 20;
  --card-rgb: 249, 248, 245;
  --primary-rgb: 16, 16, 20;
  --secondary-rgb: 232, 231, 227;
  --accent-rgb: 227, 225, 220;
  --muted-rgb: 102, 99, 95;
  --border-rgb: 211, 208, 201;
  --sidebar: var(--background);
  --sidebar-foreground: var(--foreground);
  --sidebar-border: var(--border);
  --sidebar-accent: var(--accent);
  --sidebar-accent-foreground: var(--foreground);
  --minimalism-rule: var(--border);
  --minimalism-soft-rule: color-mix(in srgb, var(--border) 45%, transparent);
  --minimalism-duration: 220ms;
  --minimalism-ease: cubic-bezier(0.22, 1, 0.36, 1);
  --font-sans: 'Geist', 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
  --font-heading: var(--font-sans);
  --font-mono: 'Geist Mono', 'IBM Plex Mono', 'Hack', 'SFMono-Regular', Consolas, 'Liberation Mono', monospace;
  --font-control: var(--font-mono);
  --radius: 0;
  --radius-xs: 0;
  --radius-sm: 0;
  --radius-md: 0;
  --shadow-xs: none;
  --shadow-sm: none;
  --shadow-md: 0 0 0 1px var(--minimalism-soft-rule);
  --shadow-lg: 0 12px 40px -24px color-mix(in srgb, var(--foreground) 30%, transparent);
  --shadow-xl: var(--shadow-lg);
  --transition: var(--minimalism-duration) var(--minimalism-ease);
  --transition-slow: 360ms var(--minimalism-ease);
  --transition-slower: 560ms var(--minimalism-ease);
  --shadcn-control-border: var(--input);
  --shadcn-focus-ring: 0 0 0 2px var(--background), 0 0 0 4px var(--ring);
  --shadcn-focus-border: var(--ring);
  --shadcn-input-background: var(--card);
  --shadcn-switch-track: var(--muted);
  --shadcn-switch-thumb-off: var(--muted-foreground);
  --shadcn-switch-thumb-on: var(--primary);
  --shadcn-hairline: var(--minimalism-soft-rule);
  --shadcn-subtle-line: var(--minimalism-rule);
  --shadcn-panel-fill: var(--background);
  --shadcn-panel-highlight: var(--muted);
  --shadcn-control-fill: var(--card);
  --shadcn-control-hover: var(--accent);
  font-family: var(--font-sans);
  color: var(--foreground);
  background: var(--background);
  font-variant-numeric: tabular-nums;
  -webkit-font-smoothing: antialiased;
}

html.dark #arcane-root.arcane-theme-minimalism,
#arcane-root.dark.arcane-theme-minimalism {
  --background: #101014;
  --foreground: #f2f1ee;
  --card: #18181c;
  --card-foreground: #f2f1ee;
  --card-hover: #26262b;
  --popover: #18181c;
  --popover-foreground: #f2f1ee;
  --primary: #e9e8e3;
  --primary-foreground: #101014;
  --secondary: #26262b;
  --secondary-foreground: #deddd8;
  --muted: #26262b;
  --muted-foreground: #aaa9b0;
  --accent: #303037;
  --accent-foreground: #f2f1ee;
  --border: #35353c;
  --input: #7a7a82;
  --ring: #e9e8e3;
  --background-rgb: 16, 16, 20;
  --foreground-rgb: 242, 241, 238;
  --card-rgb: 24, 24, 28;
  --primary-rgb: 233, 232, 227;
  --secondary-rgb: 38, 38, 43;
  --accent-rgb: 48, 48, 55;
  --muted-rgb: 170, 169, 176;
  --border-rgb: 53, 53, 60;
  --sidebar: var(--background);
  --sidebar-foreground: var(--foreground);
  --sidebar-border: var(--border);
  --sidebar-accent: var(--accent);
  --sidebar-accent-foreground: var(--foreground);
  --shadcn-control-border: var(--input);
  --shadcn-input-background: var(--card);
  --shadcn-switch-track: var(--muted);
  --shadcn-switch-thumb-off: var(--muted-foreground);
  --shadcn-switch-thumb-on: var(--primary);
  --shadcn-hairline: var(--minimalism-soft-rule);
  --shadcn-subtle-line: var(--minimalism-rule);
  --shadcn-panel-fill: var(--background);
  --shadcn-panel-highlight: var(--muted);
  --shadcn-control-fill: var(--card);
  --shadcn-control-hover: var(--accent);
  color-scheme: dark;
}

#arcane-root.arcane-theme-minimalism :is(h1, h2, h3, h4, h5, h6) {
  font-family: var(--font-heading);
  font-weight: 500;
  letter-spacing: -0.045em;
  text-wrap: balance;
}

#arcane-root.arcane-theme-minimalism :is(button, input, textarea, select, code, kbd) {
  font-family: var(--font-mono);
}

#arcane-root.arcane-theme-minimalism :is(button, a, input, textarea, select, summary, [tabindex]):focus-visible {
  outline: 2px solid var(--ring) !important;
  outline-offset: 3px;
}

#arcane-root.arcane-theme-minimalism .arcane-command-input:focus-visible {
  outline: none !important;
}

#arcane-root.arcane-theme-minimalism .arcane-command-search-row:has(> .arcane-command-input:focus-visible) {
  outline: 2px solid var(--ring);
  outline-offset: -2px;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-button, .arcane-cycle-button) {
  position: relative;
  font-family: var(--font-mono);
  letter-spacing: -0.015em;
  transition: color var(--transition), background-color var(--transition), border-color var(--transition), box-shadow var(--transition) !important;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-button, .arcane-cycle-button):active:not(:disabled) {
  filter: brightness(0.92);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-card, .arcane-feature-card, .arcane-flexi-card, .arcane-stat-card, .arcane-pricing-card, .arcane-cta-card, .arcane-testimonial-card, .minimalism-surface) {
  transition: border-color var(--transition), background-color var(--transition), box-shadow var(--transition);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-card.clickable, .arcane-card[data-variant='interactive'], a.arcane-feature-card, button.arcane-feature-card, a.arcane-flexi-card, button.arcane-flexi-card):is(:hover, :focus-visible) {
  --shadcn-card-shadow: 0 0 0 1px var(--input);
  --shadcn-card-background: var(--card-hover);
  border-color: var(--input);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-tab, .arcane-tab-bar-item, .arcane-toggle-button, .arcane-toggle-group-item, .arcane-pagination-link, .arcane-select-option, .arcane-dropdown-item, .arcane-context-menu-item, .arcane-menubar-item, .arcane-menubar-trigger, .arcane-command-item, .arcane-time-picker-option, .arcane-calendar-day, .arcane-sidebar-item, .arcane-breadcrumb-link) {
  transition: background-color var(--transition), color var(--transition), border-color var(--transition), box-shadow var(--transition);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-tabs-list, .arcane-tab-bar) {
  border: 1px solid var(--minimalism-rule);
  background: transparent !important;
  border-radius: 0 !important;
  gap: 0.25rem;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-tab, .arcane-tab-bar-item)[aria-selected='true'] {
  --shadcn-item-background: var(--foreground);
  --shadcn-item-foreground: var(--background);
  --shadcn-control-shadow: none;
  background: var(--foreground) !important;
  color: var(--background) !important;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-text-input, .arcane-textarea, .arcane-select, .arcane-otp-digit, .arcane-date-picker-trigger, .arcane-time-picker-trigger) {
  caret-color: var(--primary);
  transition: border-color var(--transition), background-color var(--transition), box-shadow var(--transition);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-text-input, .arcane-textarea)::placeholder {
  color: var(--muted-foreground);
  opacity: 1;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-text-input-wrapper, .arcane-textarea-wrapper, .arcane-select-wrapper, .arcane-date-picker, .arcane-time-picker, .arcane-otp-input, .arcane-input-group, .arcane-input-group-item) {
  min-width: 0;
  max-width: 100%;
}

#arcane-root.arcane-theme-minimalism .arcane-input-group-item:has(input, select, textarea),
#arcane-root.arcane-theme-minimalism .arcane-input-group-item:has(input, select, textarea) > div {
  flex: 1 1 0;
  min-width: 0;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-toggle-switch, .arcane-toggle-thumb, .arcane-slider-thumb, .arcane-progress, .arcane-progress-indicator) {
  border-radius: 0 !important;
}

#arcane-root.arcane-theme-minimalism .arcane-toggle-switch {
  --shadcn-control-border-color: var(--input);
  --shadcn-switch-thumb-on: var(--shadcn-switch-active);
}

#arcane-root.arcane-theme-minimalism .arcane-toggle-switch[data-arcane-state='selected'] {
  --shadcn-switch-background: var(--accent);
}

#arcane-root.arcane-theme-minimalism .arcane-toggle-switch[data-color='secondary'] {
  --shadcn-switch-thumb-on: var(--secondary-foreground);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-checkbox-wrapper, .arcane-toggle-wrapper, .arcane-radio-item) {
  min-width: 0;
}

#arcane-root.arcane-theme-minimalism .arcane-checkbox-wrapper > div:last-child:not(.arcane-checkbox) {
  min-width: 0;
}

#arcane-root.arcane-theme-minimalism .arcane-checkbox-wrapper > div:last-child > span,
#arcane-root.arcane-theme-minimalism .arcane-toggle-label {
  line-height: 1.5 !important;
  overflow-wrap: anywhere;
}

#arcane-root.arcane-theme-minimalism .arcane-checkbox[data-arcane-state='selected'] {
  --shadcn-checkbox-border: var(--input);
}

#arcane-root.arcane-theme-minimalism .arcane-checkbox-indicator,
#arcane-root.arcane-theme-minimalism .arcane-select-option-checkmark,
#arcane-root.arcane-theme-minimalism .arcane-select-option-check > span,
#arcane-root.arcane-theme-minimalism .arcane-menu-indicator {
  width: var(--shadcn-checkbox-glyph, 0.875rem);
  height: var(--shadcn-checkbox-glyph, 0.875rem);
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
  line-height: 1;
  animation: minimalism-appear 160ms var(--minimalism-ease);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-select-option-checkmark, .arcane-select-option-check > span, .arcane-menu-indicator) {
  display: inline-flex;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-checkbox-indicator, .arcane-select-option-checkmark, .arcane-select-option-check > span, .arcane-menu-indicator) > i {
  display: none !important;
}

#arcane-root.arcane-theme-minimalism .arcane-checkbox-indicator::after,
#arcane-root.arcane-theme-minimalism .arcane-select-option-checkmark::after,
#arcane-root.arcane-theme-minimalism .arcane-select-option-check > span::after,
#arcane-root.arcane-theme-minimalism [role='menuitemcheckbox'] > .arcane-menu-indicator::after {
  content: '';
  box-sizing: border-box;
  width: calc(var(--shadcn-checkbox-glyph, 0.875rem) * 0.36);
  height: calc(var(--shadcn-checkbox-glyph, 0.875rem) * 0.64);
  border-right: 2px solid currentColor;
  border-bottom: 2px solid currentColor;
  transform: translateY(-12%) rotate(45deg);
}

#arcane-root.arcane-theme-minimalism [role='menuitemradio'] > .arcane-menu-indicator::after {
  content: '';
  width: 0.375rem;
  height: 0.375rem;
  border: 1px solid currentColor;
  background: currentColor;
  border-radius: 50%;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-radio-card, .arcane-radio-button):has(input:focus-visible),
#arcane-root.arcane-theme-minimalism .arcane-radio-input:focus-visible + .arcane-radio-circle {
  outline: 2px solid var(--ring) !important;
  outline-offset: 3px;
  box-shadow: none;
}

#arcane-root.arcane-theme-minimalism input:is([type='checkbox'], [type='radio']) {
  accent-color: var(--primary);
}

#arcane-root.arcane-theme-minimalism .arcane-circular-progress {
  display: grid !important;
  grid-template-columns: minmax(0, 1fr);
  grid-template-rows: var(--arcane-circular-progress-size, 80px);
  justify-items: center;
  gap: 0;
  height: auto !important;
  width: fit-content !important;
  max-width: 100%;
}

#arcane-root.arcane-theme-minimalism .arcane-circular-progress:has(.arcane-circular-progress-label) {
  grid-template-rows: var(--arcane-circular-progress-size, 80px) auto;
  gap: 0.5rem;
}

#arcane-root.arcane-theme-minimalism .arcane-circular-progress > [data-arcane-intrinsic-shape='circular-progress-ring'] {
  position: relative !important;
  grid-area: 1 / 1;
  width: var(--arcane-circular-progress-size, 80px) !important;
  height: var(--arcane-circular-progress-size, 80px) !important;
}

#arcane-root.arcane-theme-minimalism .arcane-circular-progress-center { display: contents !important; }
#arcane-root.arcane-theme-minimalism .arcane-circular-progress-percentage { grid-area: 1 / 1; line-height: 1.2; }
#arcane-root.arcane-theme-minimalism .arcane-circular-progress-label {
  grid-area: 2 / 1;
  max-width: 100%;
  overflow-wrap: anywhere;
  text-align: center;
  line-height: 1.4;
}

#arcane-root.arcane-theme-minimalism .arcane-slider-track,
#arcane-root.arcane-theme-minimalism .arcane-progress {
  background: var(--muted) !important;
  outline: 1px solid var(--minimalism-rule);
  outline-offset: 2px;
}

#arcane-root.arcane-theme-minimalism .arcane-progress-indicator {
  background-image: repeating-linear-gradient(90deg, transparent 0, transparent 6px, var(--background) 6px, var(--background) 8px);
  transition: transform var(--minimalism-progress-duration, 560ms) var(--minimalism-ease), width var(--minimalism-progress-duration, 560ms) var(--minimalism-ease) !important;
}

#arcane-root.arcane-theme-minimalism .arcane-progress-indicator.indeterminate {
  animation-timing-function: ease-in-out !important;
}

#arcane-root.arcane-theme-minimalism .arcane-loading-spinner {
  position: relative;
  border: 0 !important;
  animation: none !important;
  display: inline-flex;
  align-items: center;
  justify-content: center;
}

#arcane-root.arcane-theme-minimalism .arcane-loading-spinner::after {
  content: '+' / '';
  font: 600 1em / 1 var(--font-mono);
  animation: minimalism-loading-glyph 800ms steps(1, end) infinite;
}

#arcane-root.arcane-theme-minimalism .arcane-skeleton {
  background-image: repeating-linear-gradient(90deg, transparent 0, transparent 6px, var(--background) 6px, var(--background) 8px) !important;
}

#arcane-root.arcane-theme-minimalism .arcane-skeleton.animate {
  animation: minimalism-loading-pulse 1800ms ease-in-out infinite !important;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-cta-card-button, .arcane-pricing-card-cta) {
  transition: color var(--transition), background-color var(--transition), border-color var(--transition);
}

#arcane-root.arcane-theme-minimalism .arcane-pricing-card-cta:hover { background-color: var(--accent) !important; border-color: var(--input) !important; }
#arcane-root.arcane-theme-minimalism .arcane-cta-card-button:hover { filter: brightness(0.92); }

#arcane-root.arcane-theme-minimalism .arcane-calendar-day-other-month { color: var(--muted-foreground); opacity: 1; }
#arcane-root.arcane-theme-minimalism .arcane-calendar-day-disabled { opacity: 0.4; }
#arcane-root.arcane-theme-minimalism .arcane-calendar-weekdays { padding-block: 0.5rem; border-block: 1px solid var(--minimalism-soft-rule); }
#arcane-root.arcane-theme-minimalism .arcane-calendar-day-today { border-color: var(--input); }

#arcane-root.arcane-theme-minimalism .arcane-chart-track { outline: 1px solid var(--minimalism-soft-rule); outline-offset: 2px; }
#arcane-root.arcane-theme-minimalism .arcane-chart-fill {
  background-image: repeating-linear-gradient(90deg, transparent 0, transparent 6px, var(--background) 6px, var(--background) 8px);
  transform-origin: left center;
  animation: minimalism-draw 700ms var(--minimalism-ease);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-dialog, .arcane-sheet-panel, .arcane-drawer, .arcane-popover, .arcane-dropdown-content, .arcane-context-menu, .arcane-command, .arcane-toast, .arcane-tooltip) {
  border-radius: 0 !important;
  border-color: var(--input) !important;
  box-shadow: var(--shadow-lg);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-dialog, .arcane-popover, .arcane-dropdown-content, .arcane-context-menu, .arcane-command, .arcane-tooltip) {
  animation: minimalism-surface-enter 220ms var(--minimalism-ease) !important;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-accordion-content, .arcane-disclosure-content, .arcane-tab-content, .arcane-empty-state, .arcane-alert, .minimalism-enter) {
  animation: minimalism-appear 220ms var(--minimalism-ease);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-data-table, .arcane-static-table) {
  font-variant-numeric: tabular-nums;
  border-collapse: collapse;
}

#arcane-root.arcane-theme-minimalism :is(.arcane-data-table th, .arcane-static-table th) {
  font-size: 0.6875rem;
  font-weight: 500;
  font-family: var(--font-mono);
  letter-spacing: 0.06em;
  text-transform: uppercase;
  background: var(--muted);
  color: var(--muted-foreground);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-data-table-row, .arcane-static-table tr) {
  transition: background-color var(--transition);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-status-badge, .arcane-badge, .arcane-kbd) {
  border-radius: 0 !important;
  font-family: var(--font-mono);
  letter-spacing: 0.025em;
}

#arcane-root.arcane-theme-minimalism hr.arcane-separator,
#arcane-root.arcane-theme-minimalism .minimalism-divider {
  border: 0;
  height: 1px;
  background: var(--minimalism-rule);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-spec-row, .arcane-slot-counter, .arcane-slot-counter-card) {
  font-variant-numeric: tabular-nums;
  animation: minimalism-appear 180ms var(--minimalism-ease);
}

#arcane-root.arcane-theme-minimalism .arcane-spec-row { gap: 0.75rem; }
#arcane-root.arcane-theme-minimalism .arcane-spec-row::after {
  content: '';
  flex: 1 1 auto;
  order: 1;
  min-width: 1rem;
  border-bottom: 1px dotted var(--minimalism-rule);
}
#arcane-root.arcane-theme-minimalism .arcane-spec-row-value { order: 2; text-align: end; }

#arcane-root.arcane-theme-minimalism :is(.shadcn-gallery-tile, .shadcn-top-announcement-bar, .shadcn-inline-hero-banner, .arcane-flexi-card-simple) {
  border-radius: 0 !important;
  transition: background-color var(--transition), border-color var(--transition), box-shadow var(--transition);
  animation: minimalism-appear 220ms var(--minimalism-ease);
}

#arcane-root.arcane-theme-minimalism :is(a.shadcn-gallery-tile, button.shadcn-gallery-tile):is(:hover, :focus-visible) {
  border-color: var(--input);
  box-shadow: 0 0 0 1px var(--input);
}

#arcane-root.arcane-theme-minimalism :is(.arcane-native-select, .arcane-field-select) {
  border-color: var(--input);
  background: var(--card);
  color: var(--foreground);
  transition: background-color var(--transition), border-color var(--transition);
}

#arcane-root.arcane-theme-minimalism .minimalism-surface {
  border: 1px solid var(--minimalism-rule);
  border-radius: 0;
  background: var(--card);
  color: var(--card-foreground);
}

#arcane-root.arcane-theme-minimalism .minimalism-label {
  font-family: var(--font-mono);
  font-size: 0.6875rem;
  line-height: 1.6;
  letter-spacing: 0.1em;
  text-transform: uppercase;
  color: var(--muted-foreground);
}

#arcane-root.arcane-theme-minimalism .minimalism-readout {
  font-family: var(--font-mono);
  font-variant-numeric: tabular-nums;
  letter-spacing: -0.035em;
}

#arcane-root.arcane-theme-minimalism :is(.kb-topbar, .kb-sidebar, .kb-sidebar-panel) {
  background: var(--background) !important;
  border-color: var(--minimalism-rule) !important;
}

#arcane-root.arcane-theme-minimalism :is(.kb-nav-group-label, .kb-sidebar-group-title, .kb-toc-title) {
  font-family: var(--font-mono);
}

#arcane-root.arcane-theme-minimalism :is(.kb-topbar-link, .kb-sidebar-link, .kb-nav-link) {
  transition: color var(--transition), background-color var(--transition);
}

#arcane-root.arcane-theme-minimalism :is(.kb-topbar-brand, .kb-topbar-link, .kb-prose, .prose) {
  font-family: var(--font-sans);
}

#arcane-root.arcane-theme-minimalism :is(.kb-prose, .prose) {
  line-height: 1.75;
}

#arcane-root.arcane-theme-minimalism :is(.kb-prose, .prose) :is(h2, h3) {
  letter-spacing: -0.035em;
}

#arcane-root.arcane-theme-minimalism :is(.kb-prose, .prose) blockquote {
  padding: 1rem 1.25rem;
  border: 1px solid var(--minimalism-rule);
  color: var(--muted-foreground);
  font-style: normal;
}

#arcane-root.arcane-theme-minimalism .toc-title {
  border: 0 !important;
  outline: 0;
  box-shadow: none !important;
  background: transparent !important;
  padding: 0 0 0.75rem !important;
  font-family: var(--font-mono);
  font-size: 0.625rem;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: var(--muted-foreground);
}

@media (min-width: 901px) {
  #arcane-root.arcane-theme-minimalism .sidebar-header.kb-sidebar-header-mobile-only { display: none !important; }
}

.minimalism-datum {
  display: flex;
  align-items: center;
  min-width: 0;
  gap: 0.625rem;
  font-family: var(--font-mono, monospace);
  font-size: 0.625rem;
  line-height: 1.6;
  letter-spacing: 0.08em;
  color: var(--muted-foreground, currentColor);
}

.minimalism-datum-label { text-transform: uppercase; overflow-wrap: anywhere; }
.minimalism-datum-value { font-variant-numeric: tabular-nums; overflow-wrap: anywhere; text-align: end; }
.minimalism-datum-mark { flex: 0 0 auto; color: var(--foreground, currentColor); }
.minimalism-datum-rule { flex: 1 1 auto; min-width: 1rem; height: 1px; background: var(--minimalism-rule, currentColor); transform-origin: left center; }
.minimalism-datum[data-animated='true'] .minimalism-datum-rule { animation: minimalism-draw 700ms var(--minimalism-ease, ease-out) both; }

.minimalism-text { font-family: inherit; overflow-wrap: anywhere; }
.minimalism-text-char { position: relative; white-space: pre-wrap; }
.minimalism-text-letter { animation: minimalism-decode-letter var(--minimalism-char-duration) var(--minimalism-ease, ease-out) var(--minimalism-char-delay) both; }
.minimalism-text[data-motion='typewriter'] .minimalism-text-letter { animation-name: minimalism-appear; animation-timing-function: steps(1, end); }
.minimalism-text[data-motion='decode'] .minimalism-text-char::before {
  content: attr(data-glyph) / '';
  position: absolute;
  inset: 0;
  overflow: hidden;
  font-family: var(--font-mono, monospace);
  color: currentColor;
  animation: minimalism-decode-glyph var(--minimalism-char-duration) steps(1, end) var(--minimalism-char-delay) both;
}
.minimalism-text-cursor { opacity: 0; animation: minimalism-cursor 600ms steps(1, end) 4; }

@keyframes minimalism-appear { from { opacity: 0; } to { opacity: 1; } }
@keyframes minimalism-surface-enter { from { opacity: 0; translate: 0 4px; } to { opacity: 1; translate: 0 0; } }
@keyframes minimalism-decode-letter { 0%, 60% { opacity: 0; } 100% { opacity: 1; } }
@keyframes minimalism-draw { from { transform: scaleX(0); } to { transform: scaleX(1); } }
@keyframes minimalism-decode-glyph {
  0% { content: attr(data-glyph) / ''; opacity: 0; }
  12% { content: attr(data-glyph) / ''; opacity: 0.55; }
  30% { content: attr(data-glyph-next) / ''; opacity: 0.55; }
  48% { content: attr(data-glyph-last) / ''; opacity: 0.45; }
  66%, 100% { content: attr(data-glyph-last) / ''; opacity: 0; }
}
@keyframes minimalism-cursor { 0%, 49% { opacity: 0.75; } 50%, 100% { opacity: 0; } }
@keyframes minimalism-loading-glyph { 0%, 100% { content: '+' / ''; } 25% { content: 'x' / ''; } 50% { content: ':' / ''; } 75% { content: '=' / ''; } }
@keyframes minimalism-loading-pulse { 0%, 100% { opacity: 0.45; } 50% { opacity: 0.9; } }

@media (hover: none) and (pointer: coarse) {
  #arcane-root.arcane-theme-minimalism :is(.arcane-button, .arcane-cycle-button, .arcane-tab, .arcane-tab-bar-item, .arcane-toggle-button, .arcane-toggle-group-item, .arcane-pagination-link, .arcane-select, .arcane-text-input:not([data-arcane-field-inner]), .arcane-text-input-container, .arcane-textarea, .arcane-date-picker-trigger, .arcane-time-picker-trigger, .arcane-dropdown-item, .arcane-context-menu-item, .arcane-menubar-item, .arcane-command-item, .arcane-calendar-day, .arcane-calendar-nav-btn) {
    min-height: 2.75rem;
  }
  #arcane-root.arcane-theme-minimalism .arcane-text-input[data-arcane-field-inner] { min-height: calc(2.75rem - 2px); }
  #arcane-root.arcane-theme-minimalism :is(.arcane-tabs-list, .arcane-tab-bar) { min-height: 3.25rem; }
  #arcane-root.arcane-theme-minimalism .arcane-calendar-nav-btn { min-width: 2.75rem; }
  #arcane-root.arcane-theme-minimalism .arcane-button[data-size^='icon'] { min-width: 2.75rem; }
  #arcane-root.arcane-theme-minimalism :is(.arcane-checkbox-wrapper, .arcane-toggle-wrapper, .arcane-radio-item) { min-height: 2.75rem; }
}

#arcane-root.arcane-theme-minimalism[data-minimalism-motion='off'],
#arcane-root.arcane-theme-minimalism [data-minimalism-motion='off'] {
  --transition: 0s;
  --transition-slow: 0s;
  --transition-slower: 0s;
  --minimalism-progress-duration: 0s;
}

[data-minimalism-motion='off'],
[data-minimalism-motion='off'] *:not(.minimalism-orbit-track):not(.minimalism-orbit-counterturn),
[data-minimalism-motion='off'] *::before,
[data-minimalism-motion='off'] *::after {
  animation: none !important;
  transition: none !important;
  scroll-behavior: auto !important;
}

[data-minimalism-motion='off'] .minimalism-text-char::before { display: none; }
[data-minimalism-motion='off'] .minimalism-text-letter { opacity: 1; }

@media (prefers-reduced-motion: reduce) {
  #arcane-root.arcane-theme-minimalism {
    --transition: 0s;
    --transition-slow: 0s;
    --transition-slower: 0s;
    --minimalism-progress-duration: 0s;
  }
  #arcane-root.arcane-theme-minimalism *:not(.minimalism-orbit-track):not(.minimalism-orbit-counterturn),
  #arcane-root.arcane-theme-minimalism *::before,
  #arcane-root.arcane-theme-minimalism *::after,
  .minimalism-text *, .minimalism-text *::before, .minimalism-datum * {
    animation: none !important;
    transition: none !important;
    scroll-behavior: auto !important;
  }
  .minimalism-text-char::before { display: none; }
  .minimalism-text-letter { opacity: 1; }
  .minimalism-datum-rule { transform: none; }
}

@media (forced-colors: active) {
  #arcane-root.arcane-theme-minimalism :focus-visible { outline: 2px solid Highlight !important; }
  #arcane-root.arcane-theme-minimalism .arcane-command-search-row:has(> .arcane-command-input:focus-visible) {
    outline-color: Highlight;
  }
  #arcane-root.arcane-theme-minimalism :is(.arcane-button, .arcane-card, .minimalism-surface) { border: 1px solid ButtonText; }
  #arcane-root.arcane-theme-minimalism .arcane-checkbox {
    border-color: ButtonText !important;
  }
  #arcane-root.arcane-theme-minimalism .arcane-checkbox-indicator { color: ButtonText !important; }
  #arcane-root.arcane-theme-minimalism .arcane-toggle-switch { border-color: ButtonText !important; }
  #arcane-root.arcane-theme-minimalism .arcane-toggle-thumb { border: 1px solid ButtonText; background: ButtonText !important; forced-color-adjust: none; box-sizing: border-box; }
  #arcane-root.arcane-theme-minimalism [data-arcane-intrinsic-shape='radio-dot'] { background: ButtonText !important; forced-color-adjust: none; }
  #arcane-root.arcane-theme-minimalism .arcane-circular-progress > [data-arcane-intrinsic-shape='circular-progress-ring'] {
    background: conic-gradient(Highlight 0deg var(--arcane-circular-progress-angle), CanvasText var(--arcane-circular-progress-angle) 360deg) !important;
    forced-color-adjust: none;
  }
  .minimalism-datum-rule { background: CanvasText; }
  #arcane-root.arcane-theme-minimalism .arcane-progress-indicator { background: Highlight !important; }
}
''';
