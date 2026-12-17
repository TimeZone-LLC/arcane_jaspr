part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _skeleton(a.ArcaneSkeleton item, a.ArcaneTheme theme) {
  final width = item.fixedWidth;
  return _motionElement(
    'div',
    animation: item.animate && !theme.reducedMotion ? 'arcane-pulse' : null,
    attrs: {'aria-hidden': 'true', 'data-skeleton': item.shape.name},
    css: {
      'flex': 'none',
      'align-self': 'start',
      'max-width': '100%',
      'width': width == null ? '${100 * (item.widthFactor ?? 1)}%' : _px(width),
      if (item.circle) 'aspect-ratio': '1' else 'height': _px(item.extent),
      'border-radius': _px(item.radius(theme)),
      'background': _color(item.fill(theme.colors)),
    },
  );
}

h.Component _separator(
  a.ArcaneSeparator item,
  a.ArcaneTheme theme,
  _Host host,
) {
  final vertical = item.vertical;
  final ink = _color(item.stroke(theme.colors));
  final size = _px(item.thickness);
  final gap = _px(item.margin ?? 0);
  final caption = item.caption;
  final icon = item.icon;
  final name = item.semantics;
  final line = item.dashed
      ? 'repeating-linear-gradient(to ${vertical ? "bottom" : "right"},$ink 0 4px,transparent 4px 8px)'
      : ink;
  final middle = !vertical && (icon != null || (caption?.isNotEmpty ?? false));
  h.Component side() =>
      _el('span', css: {'flex': '1', 'height': size, 'background': line});
  return _el(
    'div',
    attrs: {
      'data-separator': item.variant.name,
      if (item.decorative)
        'role': 'none'
      else ...{
        'role': 'separator',
        'aria-orientation': item.orientation.name,
        'aria-label': ?name,
      },
    },
    css: {
      'flex': 'none',
      'margin': vertical ? '0 $gap' : '$gap 0',
      if (!middle) 'background': line,
      if (vertical) ...{
        'width': size,
        if (item.height != null)
          'height': _px(item.height!)
        else ...{
          'align-self': 'stretch',
          'min-height': '20px',
        },
      } else ...{
        'width': '100%',
        if (!middle)
          'height': size
        else ...{
          'display': 'flex',
          'align-items': 'center',
          'gap': '8px',
          'text-align': 'center',
          'color': _color(theme.colors.muted),
        },
      },
    },
    children: [
      if (middle) ...[
        side(),
        if (icon != null) host.render(icon),
        if (caption != null && caption.isNotEmpty)
          _el(
            'span',
            css: {'max-width': '60%'},
            children: [h.Component.text(caption)],
          ),
        side(),
      ],
    ],
  );
}
