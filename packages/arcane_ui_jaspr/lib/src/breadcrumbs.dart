part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _breadcrumbs(a.BreadcrumbTrail trail, _Host host) {
  final source = trail.source;
  h.Component item(int index) {
    final entry = trail.entry(index);
    final uri = entry.destination;
    final activate = entry.activate;
    final interactive = uri != null || activate != null;
    final tag = uri != null
        ? 'a'
        : activate != null
        ? 'button'
        : 'span';
    return _el(
      'li',
      css: {
        'display': 'flex',
        'align-items': 'center',
        'max-width': '100%',
        'gap': '8px',
      },
      children: [
        if (index > 0)
          _el(
            'span',
            attrs: {'aria-hidden': 'true', 'inert': ''},
            css: {'color': 'var(--muted)', 'user-select': 'none'},
            children: [
              if (source.customSeparator case final separator?)
                host.render(separator)
              else
                h.Component.text(trail.divider),
            ],
          ),
        _el(
          tag,
          attrs: {
            if (uri != null) 'href': uri.toString(),
            if (tag == 'button') 'type': 'button',
            if (entry.current) 'aria-current': 'page',
          },
          events: {
            if (activate != null)
              'click': uri == null
                  ? (_) => activate()
                  : _localNavigation(uri, (_) => activate()),
          },
          css: {
            'display': 'flex',
            'align-items': 'center',
            'gap': '6px',
            'color': entry.current ? 'var(--ink)' : 'var(--muted)',
            if (interactive) ...{
              'min-height': 'var(--target)',
              'min-width': 'var(--target)',
              'text-decoration': 'underline',
              'background': 'transparent',
              'border': 'none',
              'padding': '0',
              'text-align': 'start',
            },
          },
          children: [
            if (entry.icon case final icon?) host.render(icon),
            _el(
              'span',
              children: [h.Component.text(source.items[index].label)],
            ),
          ],
        ),
      ],
    );
  }

  return _el(
    'nav',
    attrs: {'aria-label': source.label},
    children: [
      _el(
        'ol',
        css: {
          'display': 'flex',
          'flex-wrap': 'wrap',
          'align-items': 'center',
          'gap': '8px',
          'list-style': 'none',
          'padding': '0',
          'margin': '0',
          'font-size': '${trail.fontSize / 16}rem',
        },
        children: [for (var i = 0; i < source.items.length; i++) item(i)],
      ),
    ],
  );
}
