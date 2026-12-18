import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_ui/src/browsing.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:characters/characters.dart';

enum AvatarSize {
  xs(20, 10),
  sm(24, 12),
  md(32, 14),
  lg(40, 16),
  xl(48, 18);

  final double diameter, fontSize;
  const AvatarSize(this.diameter, this.fontSize);
  static const extraSmall = xs,
      small = sm,
      medium = md,
      large = lg,
      extraLarge = xl;
}

enum AvatarShape { circle, rounded, square }

enum AvatarGroupDirection { toLeft, toRight, toTop, toBottom }

enum AvatarBadgePosition {
  topLeft,
  topRight,
  bottomLeft,
  bottomRight;

  bool get left => this == topLeft || this == bottomLeft;
  bool get top => this == topLeft || this == topRight;
}

class ArcaneAvatarBadge extends Widget {
  final int size;
  final Color? color;
  final String? content, label;
  final AvatarBadgePosition position;
  final bool pulse;
  final ButtonVariant? _tone;

  const ArcaneAvatarBadge({
    this.size = 12,
    required Color this.color,
    this.content,
    this.label,
    this.position = AvatarBadgePosition.bottomRight,
    this.pulse = false,
    super.key,
  }) : _tone = null,
       assert(size > 0);

  const ArcaneAvatarBadge.online({
    this.size = 12,
    this.position = AvatarBadgePosition.bottomRight,
    this.pulse = false,
    super.key,
  }) : color = null,
       content = null,
       label = "Online",
       _tone = ButtonVariant.success,
       assert(size > 0);

  const ArcaneAvatarBadge.offline({
    this.size = 12,
    this.position = AvatarBadgePosition.bottomRight,
    super.key,
  }) : color = null,
       content = null,
       pulse = false,
       label = "Offline",
       _tone = null,
       assert(size > 0);

  const ArcaneAvatarBadge.busy({
    this.size = 12,
    this.position = AvatarBadgePosition.bottomRight,
    super.key,
  }) : color = null,
       content = null,
       pulse = false,
       label = "Busy",
       _tone = ButtonVariant.destructive,
       assert(size > 0);

  const ArcaneAvatarBadge.away({
    this.size = 12,
    this.position = AvatarBadgePosition.bottomRight,
    super.key,
  }) : color = null,
       content = null,
       pulse = false,
       label = "Away",
       _tone = ButtonVariant.warning,
       assert(size > 0);

  const ArcaneAvatarBadge.count(
    int count, {
    this.size = 18,
    this.position = AvatarBadgePosition.topRight,
    super.key,
  }) : color = null,
       content = '$count',
       label = null,
       pulse = false,
       _tone = ButtonVariant.destructive,
       assert(count >= 0),
       assert(size > 0);

  String get semantics => label ?? content ?? 'Status';
  int fill(Palette palette) =>
      color?.value ??
      palette.markerInk(_tone == null ? palette.muted : palette.fill(_tone));
  int ink(Palette palette) =>
      contrastRatio(fill(palette), 0xffffffff) >= 4.5 ? 0xffffffff : 0xff000000;
}

/// The label names the person or action. Keep the name available when an
/// image fails to load or when only initials fit.
class ArcaneAvatar extends Widget {
  final String? imageUrl, initials, label;
  final Uint8List? imageBytes;
  final AvatarSize size;
  final AvatarShape shape;
  final Color? borderColor, statusColor;
  final bool showStatus;
  final ArcaneAvatarBadge? badge;
  final VoidCallback? onTap;

  const ArcaneAvatar({
    this.imageUrl,
    this.imageBytes,
    this.initials,
    this.label,
    this.size = AvatarSize.md,
    this.shape = AvatarShape.circle,
    this.borderColor,
    this.showStatus = false,
    this.statusColor,
    this.badge,
    this.onTap,
    super.key,
  }) : assert(imageUrl == null || imageBytes == null);

  const ArcaneAvatar.circle({
    this.imageUrl,
    this.imageBytes,
    this.initials,
    this.label,
    this.size = AvatarSize.md,
    this.borderColor,
    this.showStatus = false,
    this.statusColor,
    this.badge,
    this.onTap,
    super.key,
  }) : shape = AvatarShape.circle,
       assert(imageUrl == null || imageBytes == null);

  const ArcaneAvatar.rounded({
    this.imageUrl,
    this.imageBytes,
    this.initials,
    this.label,
    this.size = AvatarSize.md,
    this.borderColor,
    this.showStatus = false,
    this.statusColor,
    this.badge,
    this.onTap,
    super.key,
  }) : shape = AvatarShape.rounded,
       assert(imageUrl == null || imageBytes == null);

  const ArcaneAvatar.square({
    this.imageUrl,
    this.imageBytes,
    this.initials,
    this.label,
    this.size = AvatarSize.md,
    this.borderColor,
    this.showStatus = false,
    this.statusColor,
    this.badge,
    this.onTap,
    super.key,
  }) : shape = AvatarShape.square,
       assert(imageUrl == null || imageBytes == null);

  double get diameter => size.diameter;
  double diameterFor(ArcaneTheme theme) =>
      switch (theme.controls?.buttonStyle) {
        ButtonStyleId.ascii => const <double>[24, 32, 40, 56, 72][size.index],
        ButtonStyleId.win95 => 40,
        ButtonStyleId.neubrutalism || ButtonStyleId.neucomic => const <double>[
          28,
          40,
          48,
          64,
          96,
        ][size.index],
        _ => diameter,
      };

  double radius(ArcaneTheme theme) => switch (shape) {
    _ when theme.controls?.buttonStyle == ButtonStyleId.win95 => 0,
    AvatarShape.circle => diameterFor(theme) / 2,
    AvatarShape.square => 0,
    AvatarShape.rounded => math.min(theme.radius, diameter / 3),
  };

  String get fallback {
    final text = initials?.trim() ?? '';
    if (text.isEmpty) return '?';
    if (RegExp(r'^\+\d+$').hasMatch(text)) return text;
    return text.toUpperCase().characters.take(2).toString();
  }

  /// Tint the surface so the silhouette remains visible on cards and pages.
  int background(Palette palette) {
    int channel(int shift) =>
        (((palette.surface >> shift) & 255) * .84 +
                ((palette.ink >> shift) & 255) * .16)
            .round();
    final tinted =
        0xff000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
    return contrastRatio(palette.ink, tinted) >= 4.5 ? tinted : palette.surface;
  }

  double get fallbackFontSize {
    final length = fallback.characters.length;
    return length <= 2
        ? size.fontSize
        : math.min(size.fontSize, diameter * 1.25 / length);
  }

  ArcaneAvatarBadge? get status {
    if (badge != null) return badge;
    if (!showStatus) return null;
    final pixels = 6 + size.index * 2;
    return statusColor == null
        ? ArcaneAvatarBadge.online(size: pixels)
        : ArcaneAvatarBadge(size: pixels, color: statusColor!);
  }

  String get semantics {
    final name =
        [label, initials]
            .whereType<String>()
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .firstOrNull ??
        'Avatar';
    final detail = status?.semantics;
    return detail == null ? name : '$name, $detail';
  }
}

/// Stylesheet colors and initials shared by the native and web renderers.
class AvatarFace {
  final ArcaneAvatar avatar;
  final ArcaneTheme theme;
  const AvatarFace(this.avatar, this.theme);

  ButtonStyleId? get style => theme.controls?.buttonStyle;
  ThemePalette? get palette => theme.colors.roles;
  bool get ascii => style == ButtonStyleId.ascii;
  bool get classic => style == ButtonStyleId.win95;
  bool get neon => style == ButtonStyleId.neon;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get dark => palette?.isDark == true;
  bool get intrinsic =>
      neon &&
      avatar.imageUrl == null &&
      avatar.imageBytes == null &&
      avatar.status == null &&
      avatar.onTap == null &&
      avatar.shape == AvatarShape.circle;
  int get highlight => dark ? 0xff8e8e8e : 0xffffffff;
  int get shade => dark ? 0xff1c1c1c : 0xff808080;
  double get shadow => style != ButtonStyleId.neubrutalism
      ? 0
      : dark
      ? 1
      : 2;
  bool get bold =>
      style == ButtonStyleId.neubrutalism || style == ButtonStyleId.neucomic;
  bool get muted =>
      style == ButtonStyleId.shadcn || style == ButtonStyleId.minimalism;
  double get diameter => avatar.diameterFor(theme);
  double get lineHeight => switch (style) {
    ButtonStyleId.neubrutalism => 1.7,
    ButtonStyleId.neucomic => 1.5,
    ButtonStyleId.win95 => 1.6,
    _ => 1,
  };

  double get fontSize {
    if (ascii || classic || neon) return 16;
    if (bold) return const <double>[10, 14, 16, 22, 32][avatar.size.index];
    return avatar.fallbackFontSize;
  }

  int get weight => ascii || classic || neon
      ? 400
      : muted
      ? 500
      : 600;
  int get ink => switch (palette) {
    final p? when ascii => p.accentForeground,
    final p? when muted => p.mutedForeground,
    final p? when comic => p.primaryForeground,
    final p? when bold => p.accentForeground,
    _ => theme.colors.ink,
  };
  int get fill => switch (palette) {
    _ when ascii => 0,
    final p? when muted => p.muted,
    final p? when comic => p.primary,
    final p? when bold => p.accent,
    final p? when classic => p.card,
    final p? when style == ButtonStyleId.neon => p.secondary,
    _ => avatar.background(theme.colors),
  };
  int get border =>
      avatar.borderColor?.value ??
      (comic
          ? (dark ? 0xff111315 : 0xff171717)
          : bold
          ? (dark ? 0xff080808 : 0xff000000)
          : neon
          ? palette?.border
          : null) ??
      theme.colors.surface;
  double get borderWidth => avatar.borderColor != null
      ? 2
      : comic
      ? 1
      : bold
      ? 3
      : ascii || muted || classic
      ? 0
      : 1;
}

/// Extra room for the painted edge of a stacked group, outside its layout.
class AvatarGroupViewport extends ArcaneScrollArea {
  final double paintOutset;

  const AvatarGroupViewport({
    required super.child,
    required super.direction,
    required this.paintOutset,
  }) : super(label: 'Avatar group');
}

/// Plain portraits stack. Interactive targets and status markers stay clear
/// of their neighbors. The group size controls the overflow counter.
class ArcaneAvatarGroup extends StatelessWidget {
  final List<ArcaneAvatar> avatars;
  final int maxVisible, overlap;
  final AvatarSize size;
  final AvatarGroupDirection direction;
  const ArcaneAvatarGroup({
    required this.avatars,
    this.maxVisible = 4,
    this.size = AvatarSize.md,
    this.direction = AvatarGroupDirection.toRight,
    this.overlap = 12,
    super.key,
  }) : assert(maxVisible >= 0),
       assert(overlap >= 0);

  const ArcaneAvatarGroup.toLeft({
    required this.avatars,
    this.maxVisible = 4,
    this.size = AvatarSize.md,
    this.overlap = 12,
    super.key,
  }) : direction = AvatarGroupDirection.toLeft,
       assert(maxVisible >= 0),
       assert(overlap >= 0);

  const ArcaneAvatarGroup.toRight({
    required this.avatars,
    this.maxVisible = 4,
    this.size = AvatarSize.md,
    this.overlap = 12,
    super.key,
  }) : direction = AvatarGroupDirection.toRight,
       assert(maxVisible >= 0),
       assert(overlap >= 0);

  const ArcaneAvatarGroup.toTop({
    required this.avatars,
    this.maxVisible = 4,
    this.size = AvatarSize.md,
    this.overlap = 12,
    super.key,
  }) : direction = AvatarGroupDirection.toTop,
       assert(maxVisible >= 0),
       assert(overlap >= 0);

  const ArcaneAvatarGroup.toBottom({
    required this.avatars,
    this.maxVisible = 4,
    this.size = AvatarSize.md,
    this.overlap = 12,
    super.key,
  }) : direction = AvatarGroupDirection.toBottom,
       assert(maxVisible >= 0),
       assert(overlap >= 0);

  bool get horizontal =>
      direction == AvatarGroupDirection.toLeft ||
      direction == AvatarGroupDirection.toRight;
  bool get reverse =>
      direction == AvatarGroupDirection.toLeft ||
      direction == AvatarGroupDirection.toTop;

  /// Neon initials size to their text. Each host measures the active font
  /// before applying the overlap, instead of assuming square portraits.
  bool intrinsic(ArcaneTheme theme) =>
      horizontal &&
      avatars.isNotEmpty &&
      avatars.length <= maxVisible &&
      avatars.every((item) => AvatarFace(item, theme).intrinsic);

  List<ArcaneAvatar> get visible {
    final count = avatars.length - maxVisible;
    return [
      ...avatars.take(maxVisible),
      if (count > 0)
        ArcaneAvatar(
          initials: '+$count',
          label: count == 1 ? '1 more person' : '$count more people',
          size: size,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = visible;
    if (items.isEmpty) return const SizedBox.shrink();
    if (items.any((item) => item.onTap != null || item.status != null) ||
        overlap == 0) {
      final children = reverse ? items.reversed.toList() : items;
      if (!horizontal) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: children,
          ),
        );
      }
      return Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      );
    }
    final theme = context.theme;
    final sizes = [for (final item in items) item.diameterFor(theme)];
    final cross = sizes.reduce(math.max);
    // The ASCII stylesheet clears horizontal margins so both parentheses
    // of adjacent initials remain visible.
    final separate =
        horizontal && theme.controls?.buttonStyle == ButtonStyleId.ascii;
    final offsets = <double>[];
    var extent = 0.0;
    for (final (i, diameter) in sizes.indexed) {
      if (i > 0 && !separate) {
        final smaller = math.min(sizes[i - 1], diameter);
        extent -= overlap.clamp(0.0, smaller * .4);
      }
      offsets.add(extent);
      extent += diameter;
    }
    final stack = SizedBox(
      width: horizontal ? extent : cross,
      height: horizontal ? cross : extent,
      child: Stack(
        children: [
          for (final (i, item) in items.indexed.toList().reversed)
            Positioned(
              key: item.key,
              left: horizontal
                  ? (reverse ? extent - offsets[i] - sizes[i] : offsets[i])
                  : (cross - sizes[i]) / 2,
              top: horizontal
                  ? (cross - sizes[i]) / 2
                  : (reverse ? extent - offsets[i] - sizes[i] : offsets[i]),
              width: sizes[i],
              height: sizes[i],
              child: item,
            ),
        ],
      ),
    );
    final face = AvatarFace(items.first, theme);
    return AvatarGroupViewport(
      paintOutset: face.comic ? 1 : face.shadow,
      direction: horizontal
          ? ScrollDirection.horizontal
          : ScrollDirection.vertical,
      child: stack,
    );
  }
}
