part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _avatarBadge(
  a.ArcaneAvatarBadge badge,
  a.ArcaneTheme theme, {
  bool attached = false,
}) {
  final position = badge.position;
  final content = badge.content;
  final size = badge.size;
  return _motionElement(
    'span',
    animation: badge.pulse && !theme.reducedMotion ? 'arcane-pulse' : null,
    attrs: {
      'data-avatar-badge': position.name,
      if (attached)
        'aria-hidden': 'true'
      else ...{
        'role': 'img',
        'aria-label': badge.semantics,
      },
    },
    css: {
      if (attached) ...{
        'position': 'absolute',
        if (position.top) 'top': '-2px' else 'bottom': '-2px',
        if (position.left) 'left': '-2px' else 'right': '-2px',
      },
      'display': 'inline-flex',
      'align-self': 'center',
      'align-items': 'center',
      'justify-content': 'center',
      'min-width': _px(size),
      'height': _px(size),
      'font-size': _px(math.max(1, size - 6)),
      'font-weight': '700',
      'line-height': '1',
      'white-space': 'nowrap',
      if (content != null) 'padding': '0 3px',
      'color': _color(badge.ink(theme.colors)),
      'background': _color(badge.fill(theme.colors)),
      'border': '${_px(math.min(2, size / 6))} solid var(--surface)',
      'border-radius': _px(size / 2),
    },
    children: [if (content != null) h.Component.text(content)],
  );
}

h.Component _initialsGroup(a.ArcaneAvatarGroup group, a.ArcaneTheme theme) =>
    _el(
      'div',
      attrs: {'role': 'region', 'aria-label': 'Avatar group'},
      css: {
        'display': 'flex',
        'flex-direction': group.reverse ? 'row-reverse' : 'row',
        'width': 'max-content',
        'max-width': '100%',
        'overflow-x': 'auto',
      },
      children: [
        for (final (i, avatar) in group.avatars.indexed)
          _el(
            'div',
            css: {
              'flex': 'none',
              'z-index': '${group.avatars.length - i}',
              if (i > 0)
                (group.reverse ? 'margin-right' : 'margin-left'): _px(
                  -group.overlap.toDouble(),
                ),
            },
            children: [_avatar(avatar, theme)],
          ),
      ],
    );

h.Component _avatar(a.ArcaneAvatar avatar, a.ArcaneTheme theme) {
  final action = avatar.onTap;
  final badge = avatar.status;
  final bytes = avatar.imageBytes;
  final image = bytes == null
      ? avatar.imageUrl?.trim()
      : 'data:image/png;base64,${base64Encode(bytes)}';
  final style = a.AvatarFace(avatar, theme);
  if (style.intrinsic) {
    return _el(
      'span',
      attrs: {
        'data-avatar': avatar.shape.name,
        'role': 'img',
        'aria-label': avatar.semantics,
      },
      css: {
        'display': 'block',
        'width': 'max-content',
        'overflow': 'hidden',
        'border-radius': '50%',
        'background': _color(style.fill),
        'border': '${_px(style.borderWidth)} solid ${_color(style.border)}',
        'color': _color(style.ink),
        'font-size': _px(style.fontSize),
        'font-weight': '${style.weight}',
        'letter-spacing': 'normal',
        'line-height': '1.6',
      },
      children: [h.Component.text(avatar.fallback)],
    );
  }
  // A single painted edge keeps the ink and paper on the same curve.
  // Photos and status badges still need the overlaid frame.
  final framedInitials =
      style.bold && badge == null && (image == null || image.isEmpty);
  final dimension = _px(style.diameter);
  final radius = _px(avatar.radius(theme));
  final target = action == null
      ? dimension
      : _px(math.max(48, theme.targetSize));
  return _el(
    action == null ? 'span' : 'button',
    attrs: {
      'data-avatar': avatar.shape.name,
      if (action == null) 'role': 'img' else 'type': 'button',
      'aria-label': avatar.semantics,
    },
    css: {
      'display': 'grid',
      'place-items': 'center',
      'padding': '0',
      'border': '0',
      'background': 'transparent',
      'border-radius': radius,
      'flex': 'none',
      'width': target,
      'height': target,
      'align-self': 'center',
    },
    events: {if (action != null) 'click': (_) => action()},
    children: [
      _el(
        'span',
        attrs: {'aria-hidden': 'true'},
        css: {
          'width': dimension,
          'height': dimension,
          'position': 'relative',
          'display': 'flex',
          'align-items': 'center',
          'justify-content': 'center',
          if (framedInitials) ...{
            'overflow': 'hidden',
            'box-sizing': 'border-box',
            'border': '${_px(style.borderWidth)} solid ${_color(style.border)}',
          },
          'background': _color(style.fill),
          'color': _color(style.ink),
          'border-radius': radius,
          'font-size': _px(style.fontSize),
          'font-weight': '${style.weight}',
          if (style.bold) 'letter-spacing': '.04em',
          if (style.shadow > 0)
            'box-shadow':
                '${_px(style.shadow)} ${_px(style.shadow)} ${_color(style.border)}',
          if (style.ascii) 'font-family': 'ArcaneMono, monospace',
          'line-height': '${style.lineHeight}',
        },
        children: [
          _el(
            'span',
            css: {
              'overflow': framedInitials ? 'clip' : 'hidden',
              'white-space': 'nowrap',
              // Clip at the face edge so overhanging initial strokes survive.
              'width': '100%',
              'text-align': 'center',
              if (style.ascii)
                'color': _color(style.palette?.primary ?? theme.colors.accent),
            },
            children: [
              if (style.ascii) const h.Component.text('('),
              if (style.ascii)
                _el(
                  'span',
                  css: {'color': _color(style.ink)},
                  children: [h.Component.text(avatar.fallback)],
                )
              else
                h.Component.text(avatar.fallback),
              if (style.ascii) const h.Component.text(')'),
            ],
          ),
          if (image != null && image.isNotEmpty) _AvatarPicture(image),
          if (!framedInitials)
            _el(
              'span',
              css: {
                'position': 'absolute',
                'inset': '0',
                'border-radius': 'inherit',
                if (style.classic && avatar.borderColor == null)
                  'box-shadow':
                      'inset -1px -1px ${_color(style.shade)}, inset 1px 1px ${_color(style.highlight)}'
                else if (style.borderWidth > 0)
                  'border':
                      '${_px(style.borderWidth)} solid ${_color(style.border)}',
              },
            ),
          if (badge != null) _avatarBadge(badge, theme, attached: true),
        ],
      ),
    ],
  );
}

/// Key by source so a late error from a previous URL cannot hide a new photo.
class _AvatarPicture extends h.StatefulComponent {
  final String source;
  _AvatarPicture(this.source) : super(key: h.ValueKey(source));
  @override
  h.State<_AvatarPicture> createState() => _AvatarPictureState();
}

class _AvatarPictureState extends h.State<_AvatarPicture> {
  bool failed = false;
  void fail() {
    if (mounted && !failed) setState(() => failed = true);
  }

  @override
  void initState() {
    super.initState();
    // An SSR image may already have failed before listeners were mounted.
    context.binding.addPostFrameCallback(() {
      if (mounted && browser.brokenAvatar(context)) fail();
    });
  }

  @override
  h.Component build(h.BuildContext context) => failed
      ? _el('span', attrs: {'hidden': ''})
      : _el(
          'img',
          attrs: {'alt': '', 'src': component.source},
          css: {
            'position': 'absolute',
            'inset': '0',
            'width': '100%',
            'height': '100%',
            'border-radius': 'inherit',
            'object-fit': 'cover',
            'background': 'inherit',
          },
          events: {'error': (_) => fail()},
        );
}
