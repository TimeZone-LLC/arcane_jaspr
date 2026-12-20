part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _Menu extends h.StatefulComponent {
  final a.ArcaneDropdownMenu menu;
  final _Host host;
  final a.ArcaneTheme theme;
  const _Menu(this.menu, this.host, this.theme);

  @override
  h.State<_Menu> createState() => _MenuState();
}

class _MenuState extends h.State<_Menu> {
  late final fallback = component.host.groupName();
  final path = <String>[];
  int? active;
  ({double x, double y})? origin;
  late bool open =
      (component.menu.isOpen ?? component.menu.initiallyOpen) &&
      component.menu.enabled;
  a.VoidCallback? detach;

  String get id => component.menu.id ?? fallback;
  bool get minimal =>
      component.theme.colors.roles != null &&
      component.theme.controls?.buttonStyle == a.ButtonStyleId.minimalism;
  String get edge => _color(component.theme.colors.roles!.border);

  // Resolve the current level against the latest model so persistent menus
  // never dispatch an old callback after an application state change.
  List<a.MenuItemSubmenu> get parents {
    final result = <a.MenuItemSubmenu>[];
    var level = component.menu.items;
    for (final key in path) {
      final next = level
          .whereType<a.MenuItemSubmenu>()
          .where((entry) => (entry.id ?? entry.label) == key && entry.enabled)
          .firstOrNull;
      if (next == null) break;
      result.add(next);
      level = next.children;
    }
    return result;
  }

  List<a.ArcaneMenuItem> get items =>
      parents.lastOrNull?.children ?? component.menu.items;

  @override
  void initState() {
    super.initState();
    if (open) sync();
  }

  @override
  void didUpdateComponent(_Menu oldComponent) {
    super.didUpdateComponent(oldComponent);
    final menu = component.menu;
    final requested = menu.isOpen ?? (oldComponent.menu.isOpen == null && open);
    final visible = menu.enabled && requested;
    if (open != visible) {
      detach?.call();
      detach = null;
      open = visible;
      path.clear();
      active = null;
      origin = null;
      if (open) sync();
      return;
    }
    if (!open) return;
    final depth = parents.length;
    final changedLevel = depth != path.length;
    path.length = depth;
    final index = active;
    final level = items;
    final lostChoice =
        index != null &&
        index >= 0 &&
        (index >= level.length || !level[index].enabled);
    final realign = component.menu.alignment != oldComponent.menu.alignment;
    if (realign) {
      detach?.call();
      detach = null;
    }
    if (changedLevel || lostChoice || realign) {
      sync(index: changedLevel || lostChoice ? null : index);
    }
  }

  @override
  void dispose() {
    detach?.call();
    super.dispose();
  }

  void sync({int? index, bool last = false}) {
    context.binding.addPostFrameCallback(() {
      if (!mounted || !open) return;
      if (detach == null) {
        final cleanup = browser.anchorMenu(
          context,
          component.menu.alignment,
          () => close(restore: false),
          origin: origin,
        );
        // Placement can synchronously dismiss an offscreen or disabled trigger.
        if (!open) {
          cleanup();
          return;
        }
        detach = cleanup;
      }
      final entries = items;
      final target =
          index ??
          (last
              ? entries.lastIndexWhere((item) => item.enabled)
              : entries.indexWhere((item) => item.enabled));
      browser.focusMenu(context, target);
    });
  }

  void show({bool last = false, ({double x, double y})? position}) {
    if (!component.menu.enabled) return;
    final wasOpen = open;
    detach?.call();
    detach = null;
    origin = position;
    setState(() {
      open = true;
      path.clear();
    });
    sync(last: last);
    if (!wasOpen) component.menu.onOpenChange?.call(true);
  }

  void close({bool restore = true}) {
    if (!open || !mounted) return;
    detach?.call();
    detach = null;
    if (restore) browser.focusMenu(context, null);
    setState(() {
      open = false;
      path.clear();
    });
    component.menu.onOpenChange?.call(false);
  }

  void back() {
    if (path.isEmpty) {
      close();
      return;
    }
    final key = path.last;
    setState(() => path.removeLast());
    sync(
      index: items.indexWhere(
        (item) => item is a.MenuItemSubmenu && (item.id ?? item.label) == key,
      ),
    );
  }

  void select(a.ArcaneMenuItem item) {
    if (!open || !item.enabled) return;
    if (item is a.MenuItemSubmenu) {
      setState(() => path.add(item.id ?? item.label));
      sync();
    } else {
      if (!component.menu.keepOpenOnAction) close();
      item.activate();
    }
  }

  void keydown(web.KeyboardEvent event, int from) {
    if (event.ctrlKey || event.altKey || event.metaKey) return;
    final entries = items;
    final rtl = (event.currentTarget as web.HTMLElement).matches(':dir(rtl)');
    final forward = rtl ? 'ArrowLeft' : 'ArrowRight';
    final reverse = rtl ? 'ArrowRight' : 'ArrowLeft';
    final key = event.key;
    if (key == 'Tab') {
      close();
      return;
    }
    if (key == 'Escape' || key == reverse) {
      if (key == reverse && path.isEmpty) return;
      event.preventDefault();
      event.stopPropagation();
      back();
      return;
    }
    if (key == forward && from >= 0 && entries[from] is a.MenuItemSubmenu) {
      event.preventDefault();
      select(entries[from]);
      return;
    }
    final indices = [
      if (path.isNotEmpty) -1,
      for (final (i, item) in entries.indexed)
        if (item.enabled) i,
    ];
    if (indices.isEmpty) return;
    final at = indices.indexOf(from);
    int? next = switch (key) {
      'Home' => indices.first,
      'End' => indices.last,
      'ArrowDown' => indices[(at + 1) % indices.length],
      'ArrowUp' => indices[(at - 1) % indices.length],
      _ => null,
    };
    if (next == null && key.length == 1 && key != ' ') {
      for (var i = 1; i <= indices.length; i++) {
        final index = indices[(at + i) % indices.length];
        if (index >= 0 &&
            entries[index].label.toLowerCase().startsWith(key.toLowerCase())) {
          next = index;
          break;
        }
      }
    }
    if (next == null) return;
    event.preventDefault();
    browser.focusMenu(context, next);
  }

  h.Component choice(int index, a.ArcaneMenuItem item) {
    const text = h.Component.text;
    if (item is a.MenuItemSeparator) {
      return _el(
        'div',
        attrs: {'role': 'separator'},
        css: {
          'height': '1px',
          'background': minimal ? edge : 'var(--muted)',
          'margin': minimal ? '.25rem -.25rem' : '5px 8px',
        },
      );
    }
    if (item is a.MenuItemLabel) {
      return _el(
        'div',
        attrs: {'role': 'presentation'},
        css: {
          'padding': '6px 10px',
          'font-weight': '700',
          'font-size': '.875em',
        },
        children: [text(item.label)],
      );
    }
    final colors = component.theme.colors;
    final destructive = item is a.MenuItemAction && item.destructive;
    final checked = switch (item) {
      a.MenuItemCheckbox() => item.checked,
      a.MenuItemRadio() => item.selected,
      _ => null,
    };
    final shortcut = switch (item) {
      a.MenuItemCheckbox(:final shortcut) ||
      a.MenuItemAction(:final shortcut) => shortcut,
      _ => null,
    };
    final description = item is a.MenuItemAction ? item.description : null;
    final backButton = index < 0;
    final uri = item is a.MenuItemAction ? item.destination : null;
    final navigate = item is a.MenuItemAction ? item.onNavigate : null;
    return _el(
      uri == null ? 'button' : 'a',
      key: h.ValueKey((path.length, index)),
      attrs: {
        if (uri == null) 'type': 'button' else 'href': uri.toString(),
        'role': switch (item) {
          a.MenuItemCheckbox() => 'menuitemcheckbox',
          a.MenuItemRadio() => 'menuitemradio',
          _ => 'menuitem',
        },
        'aria-label': item.label,
        'tabindex': item.enabled && active == index ? '0' : '-1',
        'data-menu-index': '$index',
        if (!item.enabled) 'disabled': '',
        if (item is a.MenuItemSubmenu) 'aria-haspopup': 'menu',
        if (checked != null) 'aria-checked': '$checked',
        if (description != null) 'aria-describedby': '$id-hint-$index',
      },
      css: {
        'display': 'flex',
        'align-items': 'center',
        'gap': '8px',
        'text-align': 'start',
        if (uri != null) ...{
          'min-height': 'var(--target)',
          'border-radius': 'var(--radius)',
          'text-decoration': 'none',
          'font-weight': '600',
        },
        'width': '100%',
        if (minimal) ...{
          'min-height': 'var(--minimalism-touch-height, 2rem)',
          'position': 'relative',
          'padding': checked == null
              ? '.375rem .5rem'
              : '.375rem .5rem .375rem 2rem',
          if (checked == null) 'font-family': 'Hack, monospace',
          'background': 'transparent',
          if (!item.enabled) 'opacity': '.5',
          'font-size': '.875rem',
          'line-height': '1.25rem',
          'font-weight': '400',
          'border': 'none',
        } else ...{
          'padding': '8px 10px',
          'border-color': 'transparent',
        },
        'color': destructive
            ? minimal
                  ? _color(colors.roles!.destructive)
                  : _color(
                      colors.textInk(colors.fill(a.ButtonVariant.destructive)),
                    )
            : 'var(--ink)',
      },
      events: {
        'focus': (event) {
          // Preserve the pointer target between focus and click. Rebuilding
          // the panel here would reset the browser's measured position.
          final target = event.currentTarget as web.HTMLElement;
          final previous = target.parentElement?.querySelector(
            '[tabindex="0"]',
          ) as web.HTMLElement?;
          if (previous != target) previous?.tabIndex = -1;
          target.tabIndex = 0;
          active = index;
        },
        'keydown': (event) {
          final key = event as web.KeyboardEvent;
          if (uri != null &&
              key.key == ' ' &&
              !key.ctrlKey &&
              !key.altKey &&
              !key.metaKey) {
            key.preventDefault();
            if (!key.repeat) (key.currentTarget as web.HTMLElement).click();
            return;
          }
          keydown(key, index);
        },
        if (uri != null)
          'click': (event) {
            if (!uri.hasScheme && navigate != null) {
              _localNavigation(uri, (target) {
                if (!component.menu.keepOpenOnAction) close();
                navigate(target);
              })(event);
            } else if (!component.menu.keepOpenOnAction) {
              close();
            }
          }
        else if (item.enabled)
          'click': (_) => backButton ? back() : select(item),
      },
      children: [
        if (minimal && checked == true)
          _el(
            'span',
            attrs: {'aria-hidden': 'true', 'data-minimal-indicator': ''},
          )
        else if (backButton || (!minimal && checked != null))
          _el(
            'span',
            attrs: {'aria-hidden': 'true'},
            children: [
              text(
                backButton
                    ? '‹'
                    : item is a.MenuItemRadio
                    ? (checked! ? '◉' : '○')
                    : (checked! ? '☑' : '☐'),
              ),
            ],
          ),
        if (item.icon != null) component.host.render(item.icon!),
        _el(
          'span',
          css: {'flex': '1', 'min-width': '0', 'overflow-wrap': 'anywhere'},
          children: [
            text(item.label),
            if (description != null)
              _el(
                'small',
                attrs: {'id': '$id-hint-$index'},
                css: {
                  'display': 'block',
                  'font-weight': '400',
                  'color': 'var(--muted)',
                },
                children: [text(description)],
              ),
          ],
        ),
        if (shortcut != null)
          _el(
            'kbd',
            css: {
              'font-size': '.8em',
              'max-width': '42%',
              'overflow-wrap': 'anywhere',
            },
            children: [text(shortcut)],
          ),
        if (item is a.MenuItemSubmenu)
          _el('span', attrs: {'aria-hidden': 'true'}, children: [text('›')]),
      ],
    );
  }

  @override
  h.Component build(h.BuildContext context) {
    final menu = component.menu;
    final button = menu.triggerButton(() => open ? close() : show());
    final parent = parents.lastOrNull;
    final entries = parent?.children ?? menu.items;
    final contextual = menu is a.ArcaneContextMenu;
    final triggerId = button.id ?? '$id-trigger';
    final destination = button.destination;
    final attributes = {
      'id': triggerId,
      if (menu.enabled) 'aria-haspopup': 'menu',
      if (menu.enabled) 'aria-expanded': '$open',
      if (open) 'aria-controls': id,
    };
    final events = <String, h.EventCallback>{
      'keydown': (event) {
        final key = event as web.KeyboardEvent;
        if (contextual) {
          if (menu.enabled &&
              (key.key == 'ContextMenu' ||
                  (key.shiftKey && key.key == 'F10'))) {
            key.preventDefault();
            show();
          }
        } else if (key.key == 'ArrowDown' || key.key == 'ArrowUp') {
          key.preventDefault();
          show(last: key.key == 'ArrowUp');
        }
      },
      if (contextual && menu.enabled)
        'contextmenu': (event) {
          final mouse = event as web.MouseEvent;
          if ((mouse.currentTarget as web.HTMLElement).matches(
            ':disabled,fieldset:disabled *',
          )) {
            return;
          }
          mouse.preventDefault();
          show(position: browser.menuOrigin(mouse));
        },
    };
    final inline =
        menu.inMenubar &&
        component.theme.controls?.buttonStyle == a.ButtonStyleId.neon;
    return _el(
      'div',
      css: {
        'width': button.fullWidth ? '100%' : 'fit-content',
        if (inline) 'line-height': '1.6',
        'max-width': '100%',
      },
      children: [
        if (contextual && menu.trigger is! a.Button)
          _el(
            'div',
            attrs: {...attributes, if (menu.enabled) 'tabindex': '0'},
            events: events,
            children: [component.host.render(menu.trigger)],
          )
        else
          _button(
            button,
            component.theme,
            component.host,
            formContext: _context(context, component.host),
            location: destination,
            attributes: {
              ...attributes,
              if (menu.inMenubar)
                'data-menubar-trigger':
                    component.theme.controls?.buttonStyle?.name ?? '',
            },
            events: events,
          ),
        if (open)
          _el(
            'div',
            attrs: {
              'id': id,
              'popover': 'manual',
              'role': 'menu',
              if (parent == null)
                'aria-labelledby': triggerId
              else
                'aria-label': parent.label,
            },
            css: {
              'position': 'fixed',
              'right': 'auto',
              'bottom': 'auto',
              'z-index': '1000',
              'margin': '0',
              if (minimal) ...{
                if (menu.width case final width?)
                  'width': _px(width)
                else ...{
                  'width': 'max-content',
                  'min-width': '8rem',
                },
                'max-width': 'calc(100vw - 2rem)',
                'padding': '.25rem',
                'border': '1px solid $edge',
                'box-shadow':
                    '0 0 0 1px color-mix(in srgb, $edge 45%, transparent)',
                'overflow-x': 'hidden',
              } else ...{
                'width': _px(menu.width ?? 260),
                'max-width': 'calc(100vw - 16px)',
                'padding': '6px',
                'border': '1px solid var(--muted)',
                'box-shadow': '0 6px 22px rgba(0,0,0,.14)',
              },
              'border-radius': 'var(--radius)',
              'background': 'var(--surface)',
              'color': 'var(--ink)',
              'overflow-y': 'auto',
            },
            children: [
              if (parent != null)
                choice(
                  -1,
                  a.MenuItemAction(
                    label:
                        'Back to ${parents.length == 1 ? button.accessibleName ?? "menu" : parents[parents.length - 2].label}',
                    onSelect: back,
                  ),
                ),
              for (final (index, item) in entries.indexed) choice(index, item),
              if (parent == null && menu.footer != null)
                _el(
                  'div',
                  attrs: {'role': 'presentation'},
                  css: {'padding': '12px'},
                  children: [component.host.render(menu.footer!)],
                ),
            ],
          ),
      ],
    );
  }
}

const _menubarCss = '''
.arcane-ui [data-minimal-indicator]{
  display:grid;place-items:center;position:absolute;left:.5rem;width:.875rem;height:.875rem
}
.arcane-ui [role=menuitemcheckbox]>[data-minimal-indicator]::after{
  content:"";box-sizing:border-box;width:36%;height:64%;
  border-right:2px solid currentColor;border-bottom:2px solid currentColor;
  transform:translateY(-12%) rotate(45deg)
}
.arcane-ui [role=menuitemradio]>[data-minimal-indicator]::after{
  content:"";width:.375rem;height:.375rem;background:currentColor;border-radius:50%
}
.arcane-ui button[data-nav-trigger]:not([data-nav-trigger=""]) > span[aria-hidden]{
  position:relative;top:-1px
}
.arcane-ui button[data-nav-trigger]:is([data-nav-trigger=neucomic],[data-nav-trigger=neubrutalism]) > span[aria-hidden]{
  top:-2px
}
.arcane-ui button[data-nav-trigger=ascii] > span[aria-hidden]{display:none!important}
.arcane-ui button[data-nav-trigger=ascii]::after{
  content:"⌄" / "";display:inline-grid;place-items:center;position:relative;top:1px;
  width:12px;font:12px/1 ArcaneMono
}
.arcane-ui button[data-menubar-trigger=win95]::first-letter{text-decoration:underline}
''';

Map<String, String> _menuTriggerStyle(MenuFace f) => {
  'display': f.neon && !f.nav
      ? 'inline-block'
      : f.classic && !f.nav
      ? 'block'
      : 'flex',
  'align-items': 'center',
  'justify-content': 'center',
  'font-family': _family(f.font),
  'font-weight': '${f.weight}',
  'font-size': '${f.size / 16}rem',
  'line-height': '${f.line / f.size}',
  'letter-spacing': _px(f.tracking),
  'text-transform': f.bold && !f.nav ? 'uppercase' : 'none',
  'background': f.neon && !f.nav ? 'revert' : 'transparent',
  if (f.neon && !f.nav) ...{
    'appearance': 'auto',
    'color-scheme': f.theme.colors.roles?.isDark == true ? 'dark' : 'light',
    'background-color': 'revert',
  },
  'color': f.nav
      ? 'var(--muted)'
      : f.neon
      ? 'ButtonText'
      : 'var(--ink)',
  'border': f.neon && !f.nav ? 'revert' : '${_px(f.edge)} solid transparent',
  'border-radius': f.neon && !f.nav ? 'revert' : _px(f.radius),
  'padding': f.classic && !f.nav
      ? '3px ${_px(f.padding)}'
      : '0 ${_px(f.padding)}',
  'gap': '4px',
  'min-height': _px(f.height),
  'min-width': '0',
  '--control-rest': 'none',
  '--control-lift': 'none',
  '--control-push': 'none',
};
