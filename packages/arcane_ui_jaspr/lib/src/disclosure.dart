part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _disclosureTrigger(
  a.DisclosureTrigger w,
  a.ArcaneTheme theme,
  h.Component Function(a.Widget) render,
) {
  final face = w.face!;
  final icon = face.mark(w.expanded);
  final ink = w.chevronColor == null
      ? face.iconInk
      : w.chevronInk(theme.colors);
  final high = _color(face.high);
  final low = _color(face.low);
  final mid = face.dark ? '#646464' : '#dfdfdf';
  final up =
      'inset -1px -1px #000,inset 1px 1px $high,inset -2px -2px $low,inset 2px 2px $mid';
  final down =
      'inset -1px -1px $high,inset 1px 1px #000,inset -2px -2px $mid,inset 2px 2px $low';
  h.Component marker() => _el(
    'span',
    attrs: {'aria-hidden': 'true', 'data-disclosure-icon': ''},
    css: {
      'display': 'inline-flex',
      'align-items': face.iconTopInset > 0 ? 'flex-start' : 'center',
      if (face.iconTopInset > 0) 'padding-top': _px(face.iconTopInset),
      'justify-content': 'center',
      'flex': 'none',
      'box-sizing': 'border-box',
      if (!face.intrinsicMarker) ...{
        // The terminal marker is a text cell. Use its actual font advance.
        'width': face.ascii ? 'auto' : _px(face.iconWidth),
        'height': _px(face.iconHeight),
      },
      'color': _color(ink),
      'font-size': _px(face.iconSize),
      'line-height': '${face.iconLineHeight}',
      'font-weight': face.classic ? '700' : '400',
      if (face.bevel) ...{
        'border': '1px solid $low',
        'background': _color(face.well),
      },
      if (face.comic) ...{
        'border-radius': '50%',
        'background': _color(face.colors.card),
      },
      'transform': 'rotate(${face.turns(w.expanded)}turn)',
      if (!theme.reducedMotion) 'transition': 'transform 180ms ease',
    },
    children: [
      if (icon == null)
        render(a.ArcaneIcon.chevronDown(size: a.IconSize.sm))
      else
        h.Component.text(icon),
    ],
  );
  return _el(
    'button',
    attrs: {
      'type': 'button',
      'aria-expanded': '${w.expanded}',
      'data-disclosure': face.style.name,
      if (face.underline) 'data-underline': '',
      if (face.ascii) 'data-disclosure-accent': '',
    },
    events: {'click': (_) => w.onPressed()},
    css: {
      'box-sizing': 'border-box',
      'display': 'flex',
      'align-items': 'center',
      'justify-content': 'flex-start',
      'gap': _px(face.iconGap),
      'padding': '${_px(face.vertical)} ${_px(face.horizontal)}',
      'width': '100%',
      'min-height': '0',
      'font-family': 'inherit',
      'text-transform': 'none',
      'text-align': 'start',
      'font-size': '16px',
      'line-height': '1',
      'background': _color(face.fill),
      'color': _color(face.colors.foreground),
      'border': 'none',
      'border-radius': face.roundTopOnly(w.expanded)
          ? '${_px(face.radius)} ${_px(face.radius)} 0 0'
          : _px(face.radius),
      'cursor': 'pointer',
      '--disclosure-hover': _color(face.hoverFill),
      '--disclosure-primary': _color(face.colors.primary),
      '--control-lift': 'none',
      '--control-push': 'none',
      '--control-hover': face.bevel ? up : 'none',
      '--control-pressed': face.bevel ? down : 'none',
      if (face.bevel) '--disclosure-raised': up,
    },
    children: [
      if (w.showChevron && face.leading) marker(),
      _el(
        'span',
        attrs: {'data-disclosure-summary': ''},
        css: {
          'min-width': '0',
          'display': 'grid',
          'flex': face.inline ? '0 1 auto' : '1 1 auto',
        },
        children: [render(w.summary)],
      ),
      if (w.showChevron && !face.leading) marker(),
    ],
  );
}

const _disclosureCss = '''
.arcane-ui button[data-disclosure]{box-shadow:var(--disclosure-raised,none)}
@media (hover:hover){
  .arcane-ui button[data-disclosure]:hover{background-color:var(--disclosure-hover)!important}
  .arcane-ui button[data-disclosure][data-underline]:hover [data-disclosure-summary]{
    text-decoration:underline;text-underline-offset:4px
  }
  .arcane-ui button[data-disclosure-accent]:hover [data-disclosure-summary] span,
  .arcane-ui button[data-disclosure-accent]:hover [data-disclosure-icon]{
    color:var(--disclosure-primary)!important
  }
}
''';
