part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

String _sunkenMeter(MeterFace f, {bool deep = false}) =>
    'inset -1px -1px ${_color(f.high)},inset 1px 1px ${_color(f.low)}'
    '${deep ? ',inset -2px -2px ${_color(f.mid)},inset 2px 2px black' : ''}';

Map<String, String> _meterAttrs(String label, double amount) => {
  'role': 'progressbar',
  'aria-label': label,
  'aria-valuemin': '0',
  'aria-valuemax': '100',
  'aria-valuenow': '${(amount * 100).round()}',
};

String _meterFont(MeterFace f) =>
    '"${f.font}", ${f.ascii ? 'monospace' : 'Arial,sans-serif'}';

h.Component _meterBar(MeterBar bar) {
  final f = bar.face;
  final transition = f.paused || f.classic
      ? 'none'
      : 'width var(--transition),transform var(--transition-slow)';
  return _el(
    'div',
    attrs: _meterAttrs(bar.label, bar.value),
    css: {
      'width': '100%',
      'font-family': _meterFont(f),
      'line-height': '${f.line}',
      'font-size': '1rem',
      'color': _color(f.ascii ? f.ink : f.p.foreground),
      if (f.classic) ...{
        'padding': '2px',
        'background': _color(f.p.card),
        'box-shadow': _sunkenMeter(f),
      },
      if (f.neon && bar.showValue) ...{
        'background': _color(f.p.secondary),
        'border-radius': '2px',
        'overflow': 'hidden',
      },
    },
    children: [
      if (f.ascii)
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {'white-space': 'pre'},
          children: [
            h.Component.text(
              '${MeterFace.blocks(bar.value)}${bar.showValue ? ' ${bar.percentage}' : ''}',
            ),
          ],
        )
      else if (f.neon && bar.showValue)
        _el(
          'div',
          css: {'background': _color(f.ink), 'border-radius': 'inherit'},
          children: [h.Component.text(bar.percentage)],
        )
      else ...[
        _el(
          'div',
          css: {
            'width': '100%',
            'height': _px(f.barHeight),
            if (f.minimal) ...{
              'outline': '1px solid ${_color(f.p.border)}',
              'outline-offset': '2px',
            },
            'background': _color(f.barTrack),
            'overflow': 'hidden',
            'border-radius': _px(f.barRadius),
            if (f.bold) 'border': '${_px(f.barStroke)} solid ${_color(f.edge)}',
            if (f.classic) ...{'padding': '2px', 'box-shadow': _sunkenMeter(f)},
            if (f.brutal)
              'box-shadow':
                  '${_px(f.shadow)} ${_px(f.shadow)} ${_color(f.edge)}',
          },
          children: [
            _el(
              'div',
              css: {
                'height': f.classic ? '11.2px' : '100%',
                'width': f.simple ? '100%' : '${bar.value * 100}%',
                if (f.simple)
                  'transform': 'translateX(${(bar.value - 1) * 100}%)',
                if (f.shadcn) 'border-radius': 'inherit',
                'transition': transition,
                'background': f.classic
                    ? 'repeating-linear-gradient(90deg,${_color(f.ink)} 0 16px,transparent 16px 18px)'
                    : _color(f.ink),
                if (f.minimal)
                  'background-image':
                      'repeating-linear-gradient(90deg,transparent 0 6px,${_color(f.p.background)} 6px 8px)',
                if (f.brutal && bar.value > 0 && bar.value < 1)
                  'border-right': '2px solid ${_color(f.edge)}',
              },
            ),
          ],
        ),
        if (bar.showValue && (f.classic || f.bold))
          _el(
            'div',
            css: {
              'text-align': 'right',
              'font-size': '.75rem',
              if (f.bold) 'font-variant-numeric': 'tabular-nums',
              if (f.classic) ...{
                'padding': '1px 2px 0',
                'line-height': '1.2',
              } else ...{
                'margin-top': '8px',
                'font-weight': '800',
                'letter-spacing': '.04em',
              },
            },
            children: [h.Component.text(bar.percentage)],
          ),
      ],
    ],
  );
}

h.Component _meterCircle(a.ArcaneCircularProgress w, MeterFace f) {
  final size = f.ringSize(w), angle = w.amount * 360;
  final inline = f.ascii || f.neon;
  final cut = f.classic ? '68%' : 'calc(100% - ${_px(f.ringStroke(w))})';
  return _el(
    'div',
    attrs: _meterAttrs(w.label ?? 'Progress', w.amount),
    css: {
      'font-family': _meterFont(f),
      'font-size': '1rem',
      'line-height': '${f.line}',
      'color': _color(f.ascii ? f.ink : f.p.foreground),
      if (!f.ascii) ...{
        'display': 'flex',
        'flex-direction': 'column',
        'align-items': 'center',
        'justify-content': 'center',
      },
      if (!inline) ...{
        'position': 'relative',
        'width': _px(size),
        'height': _px(size),
      },
      if (f.classic) ...{
        'background': _color(f.p.input),
        'box-shadow': _sunkenMeter(f, deep: true),
        'overflow': 'hidden',
      },
      if (f.minimal) ...{'height': 'auto', 'gap': '8px'},
    },
    children: [
      if (f.ascii) ...[
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {'font-size': '2em', 'vertical-align': 'middle'},
          children: [h.Component.text('○◔◑◕●'[(4 * w.amount).round()])],
        ),
        h.Component.text(
          '${w.showPercentage ? ' ${w.percentage}' : ''}${w.label == null ? '' : ' ${w.label}'}',
        ),
      ] else ...[
        if (f.minimal)
          _el(
            'span',
            css: {'height': _px(size), 'width': '100%'},
            children: [],
          ),
        if (!f.neon)
          _el(
            'div',
            css: {
              'position': 'absolute',
              'inset': f.classic ? '4.8px' : '0',
              if (f.minimal) 'height': _px(size),
              'border-radius': '50%',
              'background':
                  'conic-gradient(${_color(f.ink)} ${angle}deg,${_color(f.classic ? f.p.card : f.p.muted)} 0)',
              'mask': f.classic
                  ? 'radial-gradient(circle closest-side, transparent 0 $cut, black $cut 100%)'
                  : 'radial-gradient(farthest-side, transparent $cut, white $cut)',
            },
          ),
        if (w.showPercentage)
          _el(
            'span',
            css: {
              'font-size': '${f.percentSize / 16}rem',
              'line-height': '${f.percentHeight}',
              if (f.minimal || f.bold) 'font-variant-numeric': 'tabular-nums',
              'font-weight': f.neon
                  ? '400'
                  : f.bold
                  ? '900'
                  : '700',
              if (f.classic) ...{
                'color': _color(f.ink),
                'position': 'relative',
              },
              if (f.brutal) 'letter-spacing': '.02em',
              if (f.minimal) ...{
                'position': 'absolute',
                'top': _px(size / 2),
                'transform': 'translateY(-50%)',
              },
            },
            children: [h.Component.text(w.percentage)],
          ),
        if (w.label != null)
          _el(
            'span',
            css: {
              'font-size': '${f.labelSize / 16}rem',
              'line-height': '${f.labelHeight}',
              'font-weight': f.bold || f.classic ? '700' : '400',
              if (f.classic) 'position': 'relative',
              if (f.simple) 'color': _color(f.p.mutedForeground),
              if (f.bold) 'margin-top': '2px',
              if (f.brutal) ...{
                'letter-spacing': '.06em',
                'text-transform': 'uppercase',
              },
            },
            children: [h.Component.text(w.label!)],
          ),
      ],
    ],
  );
}

final _hourglassSources = {
  for (final scale in [1, 2, 3])
    '--hourglass-${scale}x':
        'url("data:image/png;base64,${base64Encode(hourglassStripFor(scale.toDouble()))}")',
};
final _meterCss =
    '''
@keyframes meter-rotate{to{transform:rotate(360deg)}}
@keyframes meter-ascii{0%{content:"⠋"}10%{content:"⠙"}20%{content:"⠹"}30%{content:"⠸"}40%{content:"⠼"}50%{content:"⠴"}60%{content:"⠦"}70%{content:"⠧"}80%{content:"⠇"}90%{content:"⠏"}}
@keyframes meter-minimal{0%{content:"+"}25%{content:"x"}50%{content:":"}75%{content:"="}}
@keyframes meter-glass{0%{background-position:0px 0px}${[for (final (i, end) in hourglassEnds.indexed)
      if (i < hourglassEnds.length - 1) '${100 * end / hourglassEnds.last}%{background-position:${-26 * (i + 1)}px 0px}'].join()}}
.arcane-ui [data-spinner=win95]{background-image:var(--hourglass-1x)}
@supports(background-image:image-set(url("") 1x)){
.arcane-ui [data-spinner=win95]{background-image:image-set(var(--hourglass-1x) 1x,var(--hourglass-2x) 2x,var(--hourglass-3x) 3x)}
}
.arcane-ui [data-spinner=ascii]::before{content:"⠋"}
.arcane-ui [data-spinner=minimalism]::before{content:"+"}
@media(prefers-reduced-motion:no-preference){
.arcane-ui .meter-rotate{animation:meter-rotate .75s linear infinite}
.arcane-ui .meter-glass{animation:meter-glass ${hourglassEnds.last}ms steps(1) infinite}
.arcane-ui .meter-minimal::before{animation:meter-minimal .8s steps(1) infinite;animation-play-state:inherit}
.arcane-ui .meter-ascii::before{animation:meter-ascii 1s steps(1) infinite;animation-play-state:inherit}
}
$_rangeCss''';

h.Component _meterSpinner(a.ArcaneLoadingSpinner w, MeterFace f) {
  final motion = f.ascii
      ? 'meter-ascii'
      : f.minimal
      ? 'meter-minimal'
      : f.classic
      ? 'meter-glass'
      : 'meter-rotate';
  final size = f.classic ? '26px' : '24px';
  return _motionElement(
    'span',
    attrs: {
      'role': 'status',
      'aria-label': w.label,
      'data-spinner': f.style.name,
    },
    animation: f.paused ? null : motion,
    css: {
      'display': f.ascii ? 'inline-block' : 'inline-grid',
      'place-items': 'center',
      'align-self': 'center',
      'flex': 'none',
      'color': _color(f.p.foreground),
      // Let the actual glyph set its advance. Chromium rounds a 1ch box
      // differently, shifting both the label and the adjacent meter.
      if (!f.ascii) 'width': size,
      'height': f.ascii ? '1.6em' : size,
      if (f.ascii || f.minimal) ...{
        'font-family': f.ascii ? 'ArcaneMono,monospace' : 'Hack,monospace',
        'font-size': '1rem',
        'font-weight': f.ascii ? '400' : '600',
        'line-height': f.ascii ? '1.6' : '1',
      } else if (f.classic) ...{
        ..._hourglassSources,
        'background-size': '390px 26px',
        'background-repeat': 'no-repeat',
        'image-rendering': 'pixelated',
      } else ...{
        'border-radius': '50%',
        'border': '${_px(f.spinnerStroke)} solid ${_color(f.spinnerBase)}',
        if (f.shadcn)
          'border-top-color': _color(f.ink)
        else
          'border-right-color': f.neon ? 'transparent' : _color(f.ink),
      },
    },
  );
}

const _rangeCss = '''
.arcane-ui [data-meter] input[type=range]{
  position:absolute;inset:0;z-index:1;opacity:0;cursor:pointer;appearance:none;height:100%;touch-action:pan-y
}
.arcane-ui [data-meter] input[type=range]:disabled{cursor:default}
.arcane-ui [data-meter]:has(input:disabled){opacity:.5}
.arcane-ui [data-meter] input[type=range]::-webkit-slider-thumb{appearance:none;width:1px;height:100%}
.arcane-ui [data-meter] input[type=range]::-moz-range-thumb{width:1px;border:0}
.arcane-ui [data-meter] .meter-thumb{
  display:grid;place-items:center;position:absolute;top:50%;transform:translate(-50%,-50%);white-space:nowrap
}
.arcane-ui [data-meter] input:focus-visible~.meter-thumb{outline:var(--meter-focus);outline-offset:var(--meter-offset)}
.arcane-ui [data-meter=ascii] .meter-thumb{line-height:1.6;place-content:center;align-items:normal}
.arcane-ui [data-meter=ascii] .meter-thumb::before{content:"[◆]";background:var(--meter-paper)}
.arcane-ui [data-meter=ascii] input:enabled:hover~.meter-thumb::before{content:"<◆>";color:var(--meter-hover)}
.arcane-ui [data-meter=neubrutalism] input:enabled:hover~.meter-thumb{transform:translate(-50%,calc(-50% - 1px));box-shadow:var(--meter-hover)!important}
.arcane-ui [data-meter=shadcn] input:enabled:hover~.meter-thumb{box-shadow:var(--meter-shadows),0 0 0 4px var(--meter-hover)!important}
.arcane-ui [data-meter=shadcn] input:focus-visible~.meter-thumb{outline:none;box-shadow:var(--meter-shadows),0 0 0 3px var(--meter-hover)!important}
''';

h.Component _meterSlider(a.ArcaneSlider s, MeterFace f, h.Component input) {
  final ratio = (s.effectiveValue - s.min) / (s.max - s.min);
  final pos = '${ratio * 100}%';
  final shadow = '${_px(f.shadow)} ${_px(f.shadow)} ${_color(f.edge)}';
  final hover = f.shadow + 1;
  final transition = f.paused || (!f.simple && !f.bold)
      ? 'none'
      : '100ms ease-out';
  final ascii = f.ascii;
  return _el(
    'div',
    attrs: {'data-meter': f.style.name},
    css: {
      'position': 'relative',
      'height': _px(f.sliderHeight),
      'margin-inline': ascii ? '1.625ch' : _px(f.sliderInset),
      if (ascii) 'width': 'calc(100% - 3.25ch)',
      'display': 'flex',
      'align-items': 'center',
      'font-family': 'ArcaneMono,monospace',
      'font-size': '1rem',
      'line-height': '1',
      '--meter-focus':
          '${f.brutal
              ? 3
              : f.classic
              ? 1
              : 2}px ${f.classic ? 'dotted' : 'solid'} ${_color(f.focus)}',
      '--meter-offset': _px(f.focusInset),
      '--meter-paper': _color(f.p.background),
      '--meter-hover': f.brutal
          ? '${_px(hover)} ${_px(hover)} ${_color(f.edge)}'
          : _color(ascii ? f.p.success : a.Color(f.focus).withAlpha(128).value),
      '--meter-shadows': '0 1px 3px rgba(0,0,0,.1),0 1px 2px rgba(0,0,0,.06)',
    },
    children: [
      input,
      _el(
        'span',
        attrs: {'aria-hidden': 'true'},
        css: {
          'position': 'relative',
          'width': '100%',
          'height': _px(f.trackHeight),
          if (f.minimal) ...{
            'outline': '1px solid ${_color(f.p.border)}',
            'outline-offset': '2px',
          },
          // The repeated track glyphs must never set the grid's minimum width.
          if (ascii) 'contain': 'inline-size',
          'overflow': 'hidden',
          'white-space': 'nowrap',
          if (ascii)
            'color': _color(f.asciiRule)
          else
            'background': _color(f.sliderTrack),
          if (f.bold)
            'border': '${_px(f.trackStroke)} solid ${_color(f.sliderFrame)}',
          if (f.neon || f.shadcn) 'border-radius': '999px',
          if (f.brutal) 'box-shadow': shadow,
          if (f.classic) 'box-shadow': _sunkenMeter(f, deep: true),
        },
        children: [
          if (ascii) h.Component.text('┄' * 256),
          if (!f.classic)
            _el(
              'span',
              css: {
                'position': 'absolute',
                'inset-inline-start': '0',
                'top': '0',
                'width': pos,
                'height': '100%',
                'overflow': 'hidden',
                'background': _color(ascii ? f.p.background : f.sliderFill),
                if (ascii) 'color': _color(f.ink),
                if (f.brutal && ratio > 0)
                  'border-inline-end': '2px solid ${_color(f.edge)}',
                'transition': 'width $transition',
              },
              children: [if (ascii) h.Component.text('▮' * 256)],
            ),
        ],
      ),
      _el(
        'span',
        classes: 'meter-thumb',
        attrs: {'aria-hidden': 'true'},
        css: {
          'left': pos,
          'width': _px(f.thumbWidth),
          'height': _px(f.thumbHeight),
          'transition': 'left $transition',
          if (ascii)
            'color': _color(f.p.secondaryForeground)
          else if (f.classic) ...{
            'background': _classicThumb(f),
            'transform': 'translate(-5px,-10px)',
          } else
            'background': _color(f.thumbFill),
          if (f.neon || f.shadcn) 'border-radius': '50%',
          if (f.thumbStroke > 0)
            'border': '${_px(f.thumbStroke)} solid ${_color(f.sliderFrame)}',
          if (f.brutal) 'box-shadow': shadow,
          if (f.shadcn) 'box-shadow': 'var(--meter-shadows)',
        },
      ),
    ],
  );
}

String _classicThumb(MeterFace f) {
  String path(int color, String d) => '<path fill="${_color(color)}" d="$d"/>';
  final svg =
      '<svg xmlns="http://www.w3.org/2000/svg" width="11" height="21" shape-rendering="crispEdges">'
      '${path(f.high, 'M0 0h10v1H0zM0 1h1v15H0zM1 16h1v1H1zM2 17h1v1H2zM3 18h1v1H3zM4 19h1v1H4z')}'
      '${path(f.mid, 'M1 1h8v1H1zM1 2h1v14H1zM2 16h1v1H2zM3 17h1v1H3zM4 18h1v1H4z')}'
      '${path(f.p.card, 'M2 2h7v14H2zM3 16h5v1H3zM4 17h3v1H4zM5 18h1v1H5z')}'
      '${path(f.low, 'M9 1h1v15H9zM8 16h1v1H8zM7 17h1v1H7zM6 18h1v1H6zM5 19h1v1H5z')}'
      '${path(0xff000000, 'M10 0h1v16H10zM9 16h1v1H9zM8 17h1v1H8zM7 18h1v1H7zM6 19h1v1H6zM5 20h1v1H5z')}</svg>';
  return 'url("data:image/svg+xml,${Uri.encodeComponent(svg)}")';
}
