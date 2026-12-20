part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _minimalism(a.MinimalismWidget w, a.ArcaneTheme theme, _Host host) {
  final key = w is a.MinimalismText
      ? (w.text, w.motion, w.duration, w.delay, w.cursor)
      : w.runtimeType;
  return _Minimalism(w, theme, host, key: h.ValueKey(key));
}

class _Minimalism extends h.StatefulComponent {
  final a.MinimalismWidget content;
  final a.ArcaneTheme theme;
  final _Host host;
  const _Minimalism(this.content, this.theme, this.host, {super.key});
  @override
  h.State<_Minimalism> createState() => _MinimalismState();
}

class _MinimalismState extends h.State<_Minimalism> {
  bool? visible;
  bool revealed = false;
  bool orbitStarted = false;
  a.VoidCallback? stop;

  void complete() {
    if (mounted && !revealed) setState(() => revealed = true);
  }

  @override
  void initState() {
    super.initState();
    if (!h.kIsWeb) return;
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      stop = browser.watchMotionVisibility(context, (value) {
        if (mounted && visible != value) setState(() => visible = value);
      }, onReduced: component.content is a.MinimalismReveal ? complete : null);
    });
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final w = component.content;
    final theme = component.theme;
    final host = component.host;
    const hidden = {'aria-hidden': 'true'};
    const mark = h.Component.text('+');
    final mono = theme.fonts?.mono;
    final monoFont = mono == null ? 'monospace' : '${_family(mono)}, monospace';
    final animate =
        w.animated &&
        !theme.reducedMotion &&
        switch (w) {
          a.MinimalismOrbit() => w.duration > Duration.zero,
          a.MinimalismReveal() => w.duration > Duration.zero,
          _ => true,
        };

    // Keep the same CSS animation attached across pause and resume. Orbits
    // that start static need no animation or compositor work.
    if (w is a.MinimalismOrbit) {
      orbitStarted =
          !theme.reducedMotion &&
          w.duration > Duration.zero &&
          (orbitStarted || animate);
    }
    if (w is a.MinimalismReveal && !animate) revealed = true;
    // Jaspr reconciles attributes on every update. Own the observed flags
    // here so toggling animation cannot erase an existing intersection.
    final attrs = {
      'data-minimalism': '',
      if (animate) 'data-animate': '',
      if (orbitStarted) 'data-orbit-started': '',
      if (visible != null) 'data-observed': '',
      if (visible == true) 'data-motion-visible': '',
      if (revealed) 'data-revealed': '',
    };
    String ms(Duration value) => '${value.inMicroseconds / 1000}ms';
    h.Component element;
    switch (w) {
      case a.MinimalismDatum():
        final plus = _el('span', attrs: hidden, children: [mark]);
        element = _el(
          'div',
          classes: 'au-datum',
          attrs: attrs,
          css: {
            'font-family': monoFont,
            if (theme.colors.roles case final roles?)
              '--datum-rule': _color(roles.border),
          },
          children: [
            plus,
            _el(
              'span',
              classes: 'au-label',
              children: [h.Component.text(w.label)],
            ),
            _el('span', classes: 'au-rule', attrs: hidden),
            if (w.value != null)
              _el(
                'span',
                classes: 'au-value',
                children: [h.Component.text(w.value!)],
              ),
            plus,
          ],
        );
      case a.MinimalismText():
        final css = w.style == null ? null : _textStyle(w.style!);
        if (!animate) {
          return _el('span', css: css, children: [h.Component.text(w.text)]);
        }
        element = _el(
          'span',
          classes: 'au-letters',
          css: {'--au-mono': monoFont, ...?css},
          attrs: {...attrs, 'data-motion': w.motion.name},
          children: [
            _el(
              'span',
              classes: 'au-readable',
              children: [h.Component.text(w.text)],
            ),
            _el(
              'span',
              attrs: hidden,
              children: [
                for (final unit in w.letters)
                  _el(
                    'span',
                    classes: 'au-unit',
                    attrs: {
                      if (w.motion == a.MinimalismTextMotion.decode &&
                          unit.text.trim().isNotEmpty)
                        for (var phase = 0; phase < 3; phase++)
                          'data-mark-$phase': unit.glyph(phase),
                    },
                    css: {'--at': ms(unit.start), '--span': ms(unit.duration)},
                    children: [
                      _el('span', children: [h.Component.text(unit.text)]),
                    ],
                  ),
                if (w.cursor)
                  _el(
                    'span',
                    classes: 'au-cursor',
                    css: {
                      '--at': ms(
                        (w.delay.isNegative ? Duration.zero : w.delay) +
                            w.duration,
                      ),
                    },
                    children: [const h.Component.text('_')],
                  ),
              ],
            ),
          ],
        );
      case a.MinimalismReveal():
        element = _el(
          'div',
          classes: 'au-reveal',
          events: {
            'focusin': (_) => complete(),
            'animationend': (event) {
              if ((event as web.AnimationEvent).animationName == 'au-enter' &&
                  event.target == event.currentTarget) {
                complete();
              }
            },
          },
          attrs: attrs,
          css: {'--at': ms(w.start), '--span': ms(w.span)},
          children: [host.render(w.child)],
        );
      case a.MinimalismOrbit():
        element = _el(
          'div',
          classes: 'au-orbit',
          attrs: attrs,
          css: {'--au-mono': monoFont},
          children: [
            _el(
              'span',
              classes: 'au-guides',
              attrs: hidden,
              children: [
                _el('span', classes: 'au-origin', children: [mark]),
                for (var i = 0; i < 3; i++)
                  _el(
                    'span',
                    classes: 'au-ring',
                    css: {'inset': '${w.inset(i)}%'},
                  ),
              ],
            ),
            for (var i = 0; i < w.count; i++)
              _el(
                'div',
                classes: 'au-track',
                key: w.children.isEmpty || w.children[i].key == null
                    ? null
                    : h.ValueKey(w.children[i].key),
                attrs: w.children.isEmpty ? hidden : null,
                css: {
                  '--radius-y': '${w.inset(i) - 50}cqi',
                  '--phase': '${w.phase(i)}deg',
                  '--period': ms(w.period(i)),
                },
                children: [
                  w.children.isEmpty ? mark : host.render(w.children[i]),
                ],
              ),
          ],
        );
    }
    return element;
  }
}

const _minimalismCss = r'''
.arcane-ui .au-datum{display:flex;align-items:center;gap:.625rem;font: .625rem/1.6 monospace;letter-spacing:.08em;color:var(--muted)}
.arcane-ui .au-datum>span:first-child,.arcane-ui .au-datum>span:last-child{flex:none;color:var(--ink)}
.arcane-ui .au-label{text-transform:uppercase}
.arcane-ui .au-value{text-align:end;font-variant-numeric:tabular-nums}
.arcane-ui .au-rule{flex:1 1 auto;min-width:1rem;height:1px;background:var(--datum-rule,currentColor);transform-origin:left}
.arcane-ui .au-rule:dir(rtl){transform-origin:right}
.arcane-ui .au-letters{white-space:pre-wrap}
.arcane-ui .au-readable{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap}
.arcane-ui .au-unit{position:relative}
.arcane-ui .au-cursor{opacity:0}
.arcane-ui .au-orbit{position:relative;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:.5rem;width:100%;aspect-ratio:1;container-type:inline-size;contain-intrinsic-inline-size:260px;isolation:isolate}
.arcane-ui .au-guides{position:absolute;inset:0;display:grid;place-items:center;pointer-events:none}
.arcane-ui .au-origin{opacity:.5;line-height:1.6}
.arcane-ui .au-ring{position:absolute;border:1px solid color-mix(in srgb,currentColor 20%,transparent);border-radius:50%}
.arcane-ui .au-ring::before,.arcane-ui .au-ring::after{position:absolute;content:'+';top:50%;left:0;transform:translate(-50%,-50%);font:400 .7rem/1 var(--au-mono);color:var(--muted)}
.arcane-ui .au-ring::after{left:100%}
.arcane-ui .au-track[aria-hidden]{font:400 .9rem/1 var(--au-mono)}
/* Translate just the child. A rotating square also rotates its overflow bounds. */
.arcane-ui .au-track{position:absolute;top:50%;left:50%;width:max-content;max-width:min(10rem,28cqi);
 transform:translate(-50%,-50%) rotate(var(--phase)) translateY(var(--radius-y)) rotate(calc(-1 * var(--phase)))}
/* At large text sizes the distance between rings can be less than one line.
   Let static labels size their rows, leaving decorative marks on the rings. */
@container (max-width:11rem){
.arcane-ui .au-orbit:not([data-orbit-started])>.au-track:not([aria-hidden]){position:static;transform:none;max-width:100%;flex:none}
@media (prefers-reduced-motion:reduce){
.arcane-ui .au-orbit>.au-track:not([aria-hidden]){position:static;transform:none;max-width:100%;flex:none}
}
}
@media (prefers-reduced-motion:no-preference){
.arcane-ui [data-minimalism]{--au-play:paused}
.arcane-ui [data-minimalism][data-motion-visible]{--au-play:running}
.arcane-ui .au-orbit:is(:hover,:focus-within)[data-minimalism]{--au-play:paused}
/* Lexicon layers a centered title over the decorative orbit in a Stack.
   Hovering that layer must also hold the marks in their current positions. */
.arcane-ui :has(+ :hover)>.au-orbit:has(>.au-track[aria-hidden]){--au-play:paused}
.arcane-ui .au-orbit:not([data-animate]){--au-play:paused}
.arcane-ui .au-orbit[data-orbit-started]>.au-track{animation:au-turn var(--period) linear infinite var(--au-play)}
.arcane-ui .au-datum[data-observed][data-animate]>.au-rule{animation:au-draw .7s cubic-bezier(.22,1,.36,1) both var(--au-play)}
.arcane-ui .au-reveal[data-observed][data-animate]:not([data-revealed]):not(:focus-within){animation:au-enter var(--span) cubic-bezier(.22,1,.36,1) var(--at) both var(--au-play)}
.arcane-ui .au-letters[data-observed] .au-unit>span{animation:au-letter var(--span) cubic-bezier(.22,1,.36,1) var(--at) both var(--au-play)}
.arcane-ui .au-letters[data-observed][data-motion=typewriter] .au-unit>span{animation:au-type var(--span) steps(1,end) var(--at) both var(--au-play)}
.arcane-ui .au-letters[data-observed] [data-mark-0]::before{position:absolute;inset:0;overflow:hidden;font-family:var(--au-mono);content:attr(data-mark-0);animation:au-decode var(--span) steps(1,end) var(--at) both var(--au-play)}
.arcane-ui .au-letters[data-observed] .au-cursor{animation:au-blink .6s steps(1,end) var(--at) 4 var(--au-play)}
}
@keyframes au-draw{from{transform:scaleX(0)}to{transform:scaleX(1)}}
@keyframes au-enter{from{opacity:0;transform:translateY(.75rem)}to{opacity:1;transform:none}}
@keyframes au-letter{0%,60%{opacity:0}100%{opacity:1}}
@keyframes au-type{from{opacity:0}to{opacity:1}}
@keyframes au-blink{0%,49%{opacity:.75}50%,100%{opacity:0}}
@keyframes au-decode{0%,66%,100%{opacity:0}12%{content:attr(data-mark-0);opacity:.55}30%{content:attr(data-mark-1);opacity:.55}48%{content:attr(data-mark-2);opacity:.45}}
@keyframes au-turn{
 from{transform:translate(-50%,-50%) rotate(var(--phase)) translateY(var(--radius-y)) rotate(calc(-1 * var(--phase)))}
 to{transform:translate(-50%,-50%) rotate(calc(var(--phase) + 1turn)) translateY(var(--radius-y)) rotate(calc(-1 * var(--phase) - 1turn))}
}
''';
