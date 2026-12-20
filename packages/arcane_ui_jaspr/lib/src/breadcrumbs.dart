part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _breadcrumbs(
  a.BreadcrumbTrail trail,
  _Host host,
  a.ArcaneTheme theme,
) {
  final face = a.BreadcrumbFace(theme, trail);
  final source = trail.source;
  final gap = face.themed && face.compact
      ? 'var(--crumb-gap, 0.375rem)'
      : _px(face.gap);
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
        'gap': gap,
      },
      children: [
        if (index > 0)
          _el(
            'span',
            attrs: {'aria-hidden': 'true', 'inert': ''},
            css: {
              // Print themes composite the whole separator over the page.
              if (face.themed && face.printStyle) ...{
                'color': _color(face.current),
                'opacity': '.6',
              } else
                'color': _color(face.separator),
              'user-select': 'none',
              if (face.themed) 'font-weight': '${face.dividerWeight}',
              if (face.iconDivider && source.customSeparator == null) ...{
                'font-family': 'ArcaneLucide',
                'line-height': '1',
              },
            },
            children: [
              if (source.customSeparator case final separator?)
                host.render(separator)
              else
                h.Component.text(face.divider),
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
            'color': _color(entry.current ? face.current : face.link),
            if (face.themed) ...{
              'font-weight': '${face.weight(entry.current)}',
              'font-size': 'inherit',
              'text-decoration': 'none',
            },
            if (interactive) ...{
              'min-height': face.themed ? '0' : 'var(--target)',
              if (!face.themed) ...{
                'min-width': 'var(--target)',
                'text-decoration': 'underline',
              } else ...{
                'position': 'relative',
                '--crumb-hover': _color(
                  face.compact ? face.current : face.link,
                ),
                '--crumb-fill': face.printStyle
                    ? _color(face.palette!.primary)
                    : 'transparent',
              },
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
      if (face.themed)
        _el(
          'style',
          children: [
            const h.Component.text('''
@media(min-width:640px){
  .arcane-ui [data-trail]{--crumb-gap:0.625rem}
}
.arcane-ui [data-trail] :is(a,button):is(:hover,:focus-visible,:active){
  color:var(--crumb-hover)!important;background:var(--crumb-fill)!important
}
.arcane-ui [data-trail] :is(a,button)::after{
  content:"";position:absolute;inset-inline:0;top:50%;transform:translateY(-50%);height:max(100%,var(--target))
}
'''),
          ],
        ),
      _el(
        'ol',
        attrs: {if (face.themed) 'data-trail': ''},
        css: {
          'display': 'flex',
          'flex-wrap': 'wrap',
          'align-items': 'center',
          'gap': gap,
          'list-style': 'none',
          if (face.themed) ...{
            'font-family': _family(face.font),
            'line-height': '${face.height}',
          },
          'padding': '0',
          'margin': '0',
          'font-size': '${trail.fontSize / 16}rem',
        },
        children: [for (var i = 0; i < source.items.length; i++) item(i)],
      ),
    ],
  );
}
