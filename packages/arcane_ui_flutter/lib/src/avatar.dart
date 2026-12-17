import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/pulse.dart';
import 'package:flutter/material.dart';

Widget nativeAvatarBadge(
  BuildContext context,
  a.ArcaneAvatarBadge badge,
  a.ArcaneTheme theme,
) {
  final size = badge.size.toDouble();
  final content = badge.content;
  final colors = theme.colors;
  final body = Container(
    height: size,
    width: content == null ? size : null,
    constraints: BoxConstraints(minWidth: size),
    padding: content == null ? null : const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      color: Color(badge.fill(colors)),
      border: Border.all(
        color: Color(colors.surface),
        width: math.min(size / 6, 2),
      ),
      borderRadius: BorderRadius.circular(size / 2),
    ),
    child: content == null
        ? null
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              content,
              style: TextStyle(
                fontSize: math.max(1, size - 6),
                color: Color(badge.ink(colors)),
                height: 1,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
  );
  return Semantics(
    label: badge.semantics,
    excludeSemantics: true,
    child: Align(
      widthFactor: 1,
      heightFactor: 1,
      child: motionPulse(context, theme, badge.pulse, body, scale: true),
    ),
  );
}

Widget nativeAvatar(
  BuildContext context,
  a.ArcaneAvatar avatar,
  a.ArcaneTheme theme,
  bool disabled,
) {
  final colors = theme.colors;
  final radius = BorderRadius.circular(avatar.radius(theme));
  final badge = avatar.status;
  final style = a.AvatarFace(avatar, theme);
  final textStyle = TextStyle(
    color: Color(style.ink),
    fontSize: style.fontSize,
    fontWeight: FontWeight.values[style.weight ~/ 100 - 1],
    fontFamily: style.ascii ? 'ArcaneMono' : null,
    height: 1,
  );
  final fallback = Padding(
    padding: EdgeInsets.all(style.ascii ? 0 : style.diameter * .10),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: style.ascii
          ? Text.rich(
              TextSpan(
                style: textStyle.copyWith(
                  color: Color(style.palette?.primary ?? colors.accent),
                ),
                children: [
                  const TextSpan(text: '('),
                  TextSpan(text: avatar.fallback, style: textStyle),
                  const TextSpan(text: ')'),
                ],
              ),
            )
          : Text(avatar.fallback, style: textStyle),
    ),
  );
  Widget portrait() {
    final bytes = avatar.imageBytes;
    final source = Uri.tryParse(avatar.imageUrl?.trim() ?? '');
    final ImageProvider provider;
    if (bytes != null && bytes.isNotEmpty) {
      provider = MemoryImage(bytes);
    } else if (source != null &&
        (source.isScheme('https') || source.isScheme('http')) &&
        source.host.isNotEmpty) {
      provider = NetworkImage(source.toString());
    } else {
      return fallback;
    }
    return Image(
      image: ResizeImage.resizeIfNeeded(
        (style.diameter * MediaQuery.devicePixelRatioOf(context)).ceil(),
        null,
        provider,
      ),
      fit: BoxFit.cover,
      frameBuilder: (_, child, frame, _) => frame == null ? fallback : child,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  final face = SizedBox.square(
    dimension: style.diameter,
    child: Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: style.ascii ? BorderRadius.zero : radius,
          child: DecoratedBox(
            decoration: BoxDecoration(color: Color(style.fill)),
            child: portrait(),
          ),
        ),
        if (style.classic && avatar.borderColor == null)
          const DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: Colors.white),
                top: BorderSide(color: Colors.white),
                right: BorderSide(color: Colors.black),
                bottom: BorderSide(color: Colors.black),
              ),
            ),
          )
        else if (style.borderWidth > 0)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                width: style.borderWidth,
                color: Color(style.border),
              ),
              borderRadius: radius,
            ),
          ),
        if (badge != null)
          Positioned(
            top: badge.position.top ? -2 : null,
            bottom: badge.position.top ? null : -2,
            left: badge.position.left ? -2 : null,
            right: badge.position.left ? null : -2,
            child: nativeAvatarBadge(context, badge, theme),
          ),
      ],
    ),
  );
  final interactive = avatar.onTap != null;
  final target = math.max(48.0, theme.targetSize);
  final labeled = Semantics(
    label: avatar.semantics,
    image: !interactive,
    excludeSemantics: true,
    child: face,
  );
  return Align(
    widthFactor: 1,
    heightFactor: 1,
    child: interactive
        ? TextButton(
            // The portrait already clips itself. A backgroundBuilder changes
            // TextButton's default clip and would crop the presence badge.
            clipBehavior: Clip.none,
            style: TextButton.styleFrom(
              minimumSize: Size.square(target),
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: radius),
            ),
            onPressed: disabled ? null : avatar.onTap,
            child: labeled,
          )
        : labeled,
  );
}
