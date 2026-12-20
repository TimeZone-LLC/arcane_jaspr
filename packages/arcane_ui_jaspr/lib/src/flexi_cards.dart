part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _flexiCards(a.FlexiCardRun run, a.ArcaneTheme theme, _Host host) {
  final group = run.group;
  // CSS leaves free space unused when the flex weights of a wrapped line
  // sum to less than one. Normalize all weights by the same factor.
  final unit = math.min(
    1.0,
    math.min(group.expandedFlex, group.collapsedFlex * .8),
  );
  final motion = !theme.reducedMotion && group.transitionDuration > 0;
  final timing = '${group.transitionDuration}ms cubic-bezier(.4,0,.2,1)';
  h.Component tile(int i) {
    final selected = run.active == i;
    final item = group.items[i];
    final width = group.widthLock(selected);
    final height = group.heightLock(selected);
    final color = selected ? theme.colors.focusRing : theme.borderColor;
    return _el(
      'div',
      key: item.key == null ? null : h.ValueKey(item.key),
      attrs: {'data-flexi-card': '$i', if (selected) 'data-active': ''},
      css: {
        'box-sizing': 'border-box',
        'display': 'flex',
        'flex-direction': 'column',
        'min-width': 'min(100%, ${_px(group.minCardWidth)})',
        'max-width': '100%',
        'flex':
            '${group.weight(i, run.active) / unit} 0 ${_px(width ?? group.minCardWidth)}',
        if (height != null) ...{'height': _px(height), 'overflow-y': 'auto'},
        'overflow-wrap': 'anywhere',
        'background': _color(theme.colors.surface),
        'border':
            '${_px(math.max(1, theme.borderWidth))} solid ${_color(color)}',
        'border-radius': _px(theme.radius),
        if (group.scaleHeight && selected && !theme.reducedMotion)
          'transform': 'scaleY(${group.heightScaleFactor})',
        if (motion)
          'transition':
              'flex-grow $timing, flex-basis $timing, height $timing, transform $timing, border-color $timing',
      },
      events: {
        'pointerenter': (event) {
          if ((event as web.PointerEvent).pointerType == 'mouse') {
            run.hover(i, true);
          }
        },
        'pointerleave': (_) => run.hover(i, false),
        'focusin': (_) => run.focus(i, true),
        'focusout': (event) {
          final next = browser.relatedFocus(event as web.FocusEvent);
          if (next == null ||
              !(event.currentTarget as web.Element).contains(next)) {
            run.focus(i, false);
          }
        },
        'keydown': (event) {
          if ((event as web.KeyboardEvent).key == 'Escape' &&
              run.active != null &&
              !event.defaultPrevented) {
            event.stopPropagation();
            run.dismiss();
          }
        },
      },
      children: [host.render(run.content(i))],
    );
  }

  return _el(
    'div',
    css: {
      'display': 'flex',
      'flex-wrap': 'wrap',
      'align-items': 'stretch',
      'min-width': '0',
      'gap': _px(group.gap),
    },
    children: [for (var i = 0; i < group.items.length; i++) tile(i)],
  );
}
