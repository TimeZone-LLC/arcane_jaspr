part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _skeleton(a.ArcaneSkeleton item, a.ArcaneTheme theme) {
  final width = item.fixedWidth;
  final style = theme.controls?.buttonStyle;
  final ascii = style == a.ButtonStyleId.ascii;
  final classic = style == a.ButtonStyleId.win95;
  final color = _color(item.surface(theme));
  final dark = theme.colors.roles?.isDark == true;
  final edge = dark ? '#080808' : '#000';
  final depth = dark ? '1px' : '2px';
  final stripe = _color(theme.colors.background);
  final pulse = item.pulse(theme);
  final animation = pulse == null ? null : 'arcane-pulse';
  final motion = <String, String>{
    if (pulse != null) ...{
      '--skeleton-from': '${pulse.start}',
      '--skeleton-to': '${pulse.end}',
      'animation-duration': '${pulse.milliseconds}ms',
      'animation-direction': 'alternate',
      if (pulse.steps > 0)
        'animation-timing-function': 'steps(${pulse.steps})'
      else if (style == a.ButtonStyleId.shadcn)
        'animation-timing-function': 'cubic-bezier(.4,0,.6,1)',
    },
  };
  final attrs = {'aria-hidden': 'true', 'data-skeleton': item.shape.name};
  final size = {
    'flex': 'none',
    'align-self': 'start',
    'max-width': '100%',
    'width': width == null ? '${100 * (item.widthFactor ?? 1)}%' : _px(width),
    if (item.circle) 'aspect-ratio': '1' else 'height': _px(item.extent),
    'border-radius': _px(item.radius(theme)),
  };
  if (ascii) {
    // Animate the inline glyphs before the surrounding box clips the text.
    return _el(
      'div',
      attrs: attrs,
      css: {
        ...size,
        'position': 'relative',
        'color': color,
        'font': '16px/1 ArcaneMono,monospace',
        'word-break': 'break-all',
        'overflow': 'hidden',
      },
      children: [
        _motionElement(
          'span',
          animation: animation,
          css: motion,
          children: [h.Component.text('░░▒▒▓▓▒▒' * 9)],
        ),
      ],
    );
  }
  return _motionElement(
    'div',
    animation: animation,
    attrs: attrs,
    css: {
      ...size,
      ...motion,
      if (classic) ...{
        'background':
            'repeating-conic-gradient(#c0c0c0 0 25%,#fff 0 50%) 0 0/2px 2px',
        'box-shadow': dark
            ? 'inset -1px -1px #8e8e8e,inset 1px 1px #1c1c1c'
            : 'inset -1px -1px #fff,inset 1px 1px #808080',
      } else ...{
        'background': color,
        if (style == a.ButtonStyleId.minimalism) ...{
          'background-image':
              'repeating-linear-gradient(90deg,transparent 0 6px,$stripe 6px 8px)',
        },
        if (style == a.ButtonStyleId.neubrutalism) ...{
          'box-sizing': 'border-box',
          'border': '2px solid $edge',
          'box-shadow': '$depth $depth $edge',
          'opacity': '${item.restingOpacity(theme)}',
        },
      },
    },
  );
}

h.Component _separator(
  a.ArcaneSeparator item,
  a.ArcaneTheme theme,
  _Host host,
) {
  final vertical = item.vertical;
  final style = item.labelStyle(theme);
  final id = theme.controls?.buttonStyle;
  final terminal = id == a.ButtonStyleId.ascii;
  final classic = id == a.ButtonStyleId.win95;
  final palette = theme.colors.roles;
  final dark = palette?.isDark == true;
  final stacked =
      style != null &&
      (classic || id == a.ButtonStyleId.neon) &&
      item.icon == null &&
      item.caption!.isNotEmpty;
  final inset =
      classic &&
      palette != null &&
      item.icon == null &&
      !item.dashed &&
      item.color == null;
  final shade = dark ? '#1c1c1c' : '#808080';
  final highlight = dark ? '#8e8e8e' : '#fff';
  final comic = id == a.ButtonStyleId.neucomic;
  final bold = comic || id == a.ButtonStyleId.neubrutalism;
  final ink = _color(item.ruleColor(theme));
  final glyphRule =
      terminal && !item.dashed && !vertical && item.thickness == 1;
  final size = _px(item.thickness);
  final gap = _px(item.margin ?? 0);
  final caption = item.caption;
  final icon = item.icon;
  final name = item.semantics;
  final line = item.dashed
      ? 'repeating-linear-gradient(to ${vertical ? "bottom" : "right"},$ink 0 4px,transparent 4px 8px)'
      : ink;
  final middle =
      !stacked && !vertical && (icon != null || (caption?.isNotEmpty ?? false));
  h.Component side() => _el(
    'span',
    attrs: {'aria-hidden': 'true'},
    css: {
      'display': 'block',
      'flex': '1',
      if (glyphRule) ...{
        'font': '16px/1.6 ArcaneMono,monospace',
        'color': ink,
        'overflow': 'hidden',
        'white-space': 'nowrap',
        'user-select': 'none',
      } else ...{
        'height': size,
        'background': line,
      },
    },
    children: glyphRule ? [h.Component.text('─' * 400)] : null,
  );
  // The terminal stylesheet distributes the two rules and two empty
  // stretches equally, leaving the caption at its intrinsic width.
  h.Component spacer() => _el('span', css: {'flex': '1'});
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
      if (inset) ...{
        'background': 'transparent',
        'box-shadow': vertical
            ? 'inset 1px 0 $shade, inset 2px 0 $highlight'
            : 'inset 0 1px $shade, inset 0 2px $highlight',
      } else if (!middle)
        'background': line,
      if (vertical) ...{
        'width': inset ? '2px' : size,
        if (item.height != null)
          'height': _px(item.height!)
        else ...{
          'align-self': 'stretch',
          'min-height': '20px',
        },
      } else ...{
        'width': '100%',
        if (stacked) ...{
          'font-family': _family(theme.font),
          'font-size': '16px',
          'line-height': '1.6',
          'text-align': 'start',
          'color': _color(palette?.foreground ?? theme.colors.ink),
        },
        if (!middle)
          'height': inset ? '2px' : size
        else ...{
          'display': 'flex',
          'align-items': 'center',
          'gap': style == null
              ? '8px'
              : terminal
              ? '0'
              : '16px',
          if (bold && style != null) 'background': comic ? '#171717' : '#000',
          'text-align': 'center',
          'color': _color(theme.colors.muted),
        },
      },
    },
    children: [
      if (stacked) ...[
        side(),
        _el('span', children: [h.Component.text(caption!)]),
        side(),
      ] else if (middle) ...[
        side(),
        if (terminal && style != null) spacer(),
        if (icon != null) host.render(icon),
        if (caption != null && caption.isNotEmpty)
          _el(
            'span',
            css: {
              'max-width': '60%',
              if (style != null) ..._textStyle(style),
              if (terminal) 'color': ink,
              if (bold && style != null) 'text-transform': 'uppercase',
            },
            children: [h.Component.text(caption)],
          ),
        if (terminal && style != null) spacer(),
        side(),
      ],
    ],
  );
}
