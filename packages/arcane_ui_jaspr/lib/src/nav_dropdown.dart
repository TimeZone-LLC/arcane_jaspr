part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _NavDropdown extends h.StatefulComponent {
  final a.ArcaneNavDropdown menu;
  final _Host host;
  final a.ArcaneTheme theme;
  const _NavDropdown(this.menu, this.host, this.theme);
  @override
  h.State<_NavDropdown> createState() => _NavDropdownState();
}

class _NavDropdownState extends h.State<_NavDropdown> {
  late final id = component.host.groupName();
  bool open = false, transient = false;
  Timer? departure;
  a.VoidCallback? detach;

  void show({bool hover = false}) {
    departure?.cancel();
    if (open) {
      if (!hover) transient = false;
      return;
    }
    transient = hover;
    setState(() => open = true);
    place();
  }

  void place() {
    context.binding.addPostFrameCallback(() {
      if (!mounted || !open || detach != null) return;
      final cleanup = browser.anchorMenu(
        context,
        component.menu.alignRight
            ? a.DropdownAlignment.right
            : a.DropdownAlignment.left,
        () => close(restore: false),
      );
      if (open) {
        detach = cleanup;
      } else {
        cleanup();
      }
    });
  }

  void close({bool restore = true}) {
    departure?.cancel();
    if (!open || !mounted) return;
    detach?.call();
    detach = null;
    if (restore) browser.focusMenu(context, null);
    setState(() => open = false);
  }

  @override
  void didUpdateComponent(_NavDropdown previous) {
    super.didUpdateComponent(previous);
    if (open && previous.menu.alignRight != component.menu.alignRight) {
      detach?.call();
      detach = null;
      place();
    }
  }

  @override
  void dispose() {
    departure?.cancel();
    detach?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final menu = component.menu;
    return _el(
      'div',
      css: {'width': 'fit-content', 'max-width': '100%'},
      events: {
        'pointerenter': (event) {
          if ((event as web.PointerEvent).pointerType == 'mouse') {
            show(hover: true);
          }
        },
        'pointerleave': (_) {
          if (!transient) return;
          departure?.cancel();
          departure = Timer(const Duration(milliseconds: 180), () {
            if (transient) close(restore: false);
          });
        },
        'keydown': (event) {
          if (open && (event as web.KeyboardEvent).key == 'Escape') {
            event.preventDefault();
            event.stopPropagation();
            close();
          }
        },
      },
      children: [
        _button(
          menu.trigger(() {
            if (open && !transient) {
              close();
            } else {
              show();
            }
          }),
          component.theme,
          component.host,
          formContext: _context(context, component.host),
          attributes: {
            'data-nav-trigger':
                component.theme.controls?.buttonStyle?.name ?? '',
            'aria-expanded': '$open',
            if (open) 'aria-controls': id,
          },
        ),
        if (open)
          _el(
            'nav',
            attrs: {'id': id, 'popover': 'manual', 'aria-label': menu.label},
            css: {
              'position': 'fixed',
              'right': 'auto',
              'bottom': 'auto',
              'z-index': '1000',
              'margin': '0',
              'width': _px(menu.width),
              'max-width': 'calc(100vw - 16px)',
              'padding': '10px',
              'border': '1px solid var(--muted)',
              'border-radius': 'var(--radius)',
              'background': 'var(--surface)',
              'color': 'var(--ink)',
              'overflow-y': 'auto',
              'box-shadow': '0 6px 22px rgba(0,0,0,.14)',
            },
            events: {
              'focusin': (_) => transient = false,
              'click': (event) {
                if (_plainClick(event as web.MouseEvent) &&
                    (event.target as web.Element).closest('a[href]') != null) {
                  close(restore: false);
                }
              },
            },
            children: [component.host.render(menu.panel(close))],
          ),
      ],
    );
  }
}
