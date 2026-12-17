part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

const _screenCss = '''
.arcane-screen{container-type:inline-size;position:relative;isolation:isolate;height:100dvh;overflow:hidden}
.arcane-screen-inner{height:100%;overflow:auto}
.arcane-screen-main{min-width:0}
.arcane-screen-padded{padding:16px}
.arcane-screen-action{display:flex;justify-content:flex-end;padding:8px 16px}
.arcane-screen-bounded{height:100dvh;display:flex;flex-direction:column;overflow:auto}
.arcane-screen-bounded>*{flex:1;min-height:0}
@container (min-width:600px){
  .arcane-screen-inner{display:flex}
  .arcane-screen-inner>aside{width:min(280px,35%);overflow:auto}
  .arcane-screen-main{display:flex;flex:1;flex-direction:column}
  .arcane-screen-main>header{max-height:35%;overflow:auto}
  .arcane-screen-main>footer{max-height:30%;overflow:auto}
  .arcane-screen-action{max-height:25%;overflow:auto}
  .arcane-screen-body{min-height:0;flex:1;overflow:auto}
  .arcane-screen-padded{padding:24px}
}
''';

h.Component _screen(a.FillScreen s, _Host host) {
  final render = host.render;
  return _el(
    'div',
    classes: 'arcane-screen',
    children: [
      if (s.background != null)
        _el(
          'div',
          attrs: {'inert': ''},
          css: {'position': 'absolute', 'inset': '0', 'z-index': '-1'},
          children: [render(s.background!)],
        ),
      _el(
        'div',
        classes: 'arcane-screen-inner',
        children: [
          if (s.sidebar != null) _el('aside', children: [render(s.sidebar!)]),
          _el(
            'div',
            classes: 'arcane-screen-main',
            children: [
              if (s.header != null)
                _el('header', children: [render(s.header!)]),
              _el(
                'div',
                classes:
                    'arcane-screen-body${s.boundedBody ? ' arcane-screen-bounded' : ''}${s.gutter ? ' arcane-screen-padded' : ''}',
                children: [render(s.child)],
              ),
              if (s.fab != null)
                _el(
                  'div',
                  classes: 'arcane-screen-action',
                  children: [render(s.fab!)],
                ),
              if (s.footer != null)
                _el('footer', children: [render(s.footer!)]),
            ],
          ),
        ],
      ),
      if (s.foreground != null)
        _el(
          'div',
          attrs: {'inert': ''},
          css: {'position': 'absolute', 'inset': '0', 'pointer-events': 'none'},
          children: [render(s.foreground!)],
        ),
    ],
  );
}
