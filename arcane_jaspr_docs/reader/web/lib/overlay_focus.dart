part of 'screen.dart';

// The toolbar stays usable while navigation covers the article. The
// stylesheet and palette popups can open from either of those two regions.
extension _OverlayFocus on _DocumentState {
  web.HTMLElement? _control(String label) => web.document.querySelector(
    '.reader-toolbar button[aria-label="$label"],'
    '.reader-layers button[aria-label="$label"]',
  ) as web.HTMLElement?;

  void _syncControls(ReaderFrame? previous) {
    final current = component.frame;
    final browsing = current.dismissDrawer != null;
    final wasBrowsing = previous?.dismissDrawer != null;
    final root = web.document.querySelector('.reader-document');
    if (root == null) return;

    void set(web.Element? el, String name, String? value) {
      if (el == null || el.getAttribute(name) == value) return;
      if (value == null) {
        el.removeAttribute(name);
      } else {
        el.setAttribute(name, value);
      }
    }

    void link(String label, String id, web.Element? panel) {
      final control = _control(label);
      set(control, 'aria-expanded', '${panel != null}');
      set(control, 'aria-controls', panel != null ? id : null);
      set(panel, 'id', id);
    }

    final layers = root.querySelector('.reader-layers');
    final drawer = layers?.querySelector(
      '[aria-label="Documentation navigation"]',
    ) as web.HTMLElement?;
    void syncPickers() {
      if (!mounted) return;
      final frame = component.frame;
      link(
        browsing ? 'Close navigation' : 'Browse docs',
        'docs-drawer',
        drawer,
      );
      set(_control('Reader theme'), 'aria-description', frame.themeLabel);
      set(_control('Palette'), 'aria-description', frame.paletteLabel);
      link(
        'Reader theme',
        'docs-themes',
        layers?.querySelector('[aria-label="Stylesheets"]'),
      );
      link(
        'Palette',
        'docs-palettes',
        layers?.querySelector('[aria-label="Palettes"]'),
      );

      // Pointer backdrops have an equivalent Escape action.
      final backdrops = layers?.querySelectorAll(
        ':scope > div > [role=button]',
      );
      if (backdrops != null) {
        for (var i = 0; i < backdrops.length; i++) {
          final backdrop = backdrops.item(i) as web.Element;
          set(backdrop, 'tabindex', '-1');
          set(backdrop, 'aria-hidden', 'true');
        }
      }
      _controlObserver?.takeRecords();
    }

    // The compact drawer measures and rebuilds after the first paint.
    // Jaspr can remove host attributes when it reconciles those buttons.
    // Observe just the controls, with idempotent writes and no article observer.
    _controlObserver?.disconnect();
    final observer = _controlObserver = web.MutationObserver(syncPickers.toJS);
    final options = web.MutationObserverInit(
      childList: true,
      subtree: true,
      attributeFilter: [
        for (final name in [
          'aria-description',
          'aria-expanded',
          'aria-controls',
        ])
          name.toJS,
      ].toJS,
      attributes: true,
    );
    final toolbar = root.querySelector('.reader-toolbar');
    if (toolbar != null) observer.observe(toolbar, options);
    if (layers != null) observer.observe(layers, options);
    syncPickers();

    // Inert leaves the original document height and scrollbar intact.
    final page = root.querySelector('.reader-toolbar')?.nextElementSibling;
    page?.toggleAttribute('inert', browsing);
    root.querySelector('.reader-skip')?.toggleAttribute('inert', browsing);
    // A surviving picker owns focus across drawer breakpoint changes.
    if (current.picker != null) return;
    final focus = web.FocusOptions(preventScroll: true);
    if (browsing && !wasBrowsing) {
      drawer?.focus(focus);
    } else if (wasBrowsing && !browsing) {
      final navigated =
          previous?.page != current.page ||
          previous?.reopens != current.reopens;
      (navigated ? _article : _control('Browse docs') ?? _article)?.focus(
        focus,
      );
    }
  }

  void _overlayKey(web.KeyboardEvent key) {
    if (key.isComposing ||
        key.defaultPrevented ||
        key.altKey ||
        key.ctrlKey ||
        key.metaKey) {
      return;
    }
    final frame = component.frame;
    final picker = frame.picker;
    if (key.key == 'Escape') {
      key.preventDefault();
      if (picker != null) {
        frame.dismissPicker();
      } else {
        frame.dismissDrawer?.call();
      }
    } else if (picker != null && key.key == 'Tab') {
      // Resume ordinary Tab / Shift+Tab traversal at the opener instead of
      // following the popup's position at the end of the document.
      _control(picker)?.focus(web.FocusOptions(preventScroll: true));
      _tabExit = true;
      frame.dismissPicker();
    } else if (picker != null && (key.key == 'Home' || key.key == 'End')) {
      final rows = web.document.querySelectorAll(
        '.reader-layers > div:last-child button:enabled',
      );
      if (rows.length == 0) return;
      key.preventDefault();
      final index = key.key == 'Home' ? 0 : rows.length - 1;
      (rows.item(index) as web.HTMLElement).focus();
    }
  }
}
