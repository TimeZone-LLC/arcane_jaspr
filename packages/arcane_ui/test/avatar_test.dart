import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('avatar initials preserve graphemes, status and accessible names', () {
    const avatar = ArcaneAvatar.rounded(
      initials: ' 👩🏽‍💻e\u0301m ',
      label: ' Emi ',
      showStatus: true,
    );
    expect(avatar.fallback, '👩🏽‍💻E\u0301');
    expect(avatar.fallbackFontSize, AvatarSize.medium.fontSize);
    expect(avatar.semantics, 'Emi, Online');
    expect(avatar.radius(ArcaneTheme.shadcn), lessThan(avatar.diameter / 2));
    expect(const ArcaneAvatar.square().radius(ArcaneTheme.shadcn), 0);
    expect(const ArcaneAvatar.circle().radius(ArcaneTheme.shadcn), 16);
    expect(const ArcaneAvatar(initials: '   ').fallback, '?');
    expect(const ArcaneAvatar(initials: '+123').fallback, '+123');
    expect(const ArcaneAvatar(initials: '+abc').fallback, '+A');
    expect(AvatarSize.values.map((v) => v.diameter), [20, 24, 32, 40, 48]);
  });

  test('avatar overflow preserves source order, count, size and direction', () {
    const members = [
      ArcaneAvatar(initials: 'A'),
      ArcaneAvatar(initials: 'B'),
      ArcaneAvatar(initials: 'C'),
    ];
    const left = ArcaneAvatarGroup.toLeft(
      avatars: members,
      maxVisible: 1,
      size: AvatarSize.extraLarge,
    );
    expect(left.visible.map((a) => a.fallback), ['A', '+2']);
    expect(left.visible.last.semantics, '2 more people');
    expect(left.visible.last.diameter, 48);
    expect(left.reverse && left.horizontal, isTrue);
    expect(
      const ArcaneAvatarGroup.toRight(
        avatars: members,
        maxVisible: 2,
      ).visible.last.semantics,
      '1 more person',
    );
    expect(
      const ArcaneAvatarGroup.toTop(
        avatars: members,
        maxVisible: 0,
      ).visible.single.fallback,
      '+3',
    );
    expect(const ArcaneAvatarGroup.toBottom(avatars: []).visible, isEmpty);
  });

  test('portrait edges do not change the scrollable stack dimensions', () {
    const group = ArcaneAvatarGroup.toRight(
      avatars: [
        ArcaneAvatar(initials: 'AB'),
        ArcaneAvatar(initials: 'CD'),
        ArcaneAvatar(initials: 'EF'),
      ],
    );
    for (final (style, dark, outset) in [
      (ButtonStyleId.neubrutalism, false, 2),
      (ButtonStyleId.neubrutalism, true, 1),
      (ButtonStyleId.neucomic, false, 1),
      (ButtonStyleId.shadcn, false, 0),
    ]) {
      final theme = ArcaneTheme(
        style.name,
        columns: ArcaneTheme.grid,
        controls: ControlConfig(buttonStyle: style),
        colors: Palette.fromSeed(ThemeSeed(primary: 0xff101014, isDark: dark)),
      );
      final context = BuildContext(
        (type) => type == Theme ? Theme(data: theme, child: group) : null,
        services: PlatformServices(),
        confirm: (_, _) async => false,
        notify: (_) {},
      );
      final viewport = group.build(context) as AvatarGroupViewport;
      expect(viewport.paintOutset, outset);
      expect(viewport.direction, ScrollDirection.horizontal);
      final size = group.avatars.first.diameterFor(theme);
      final stack = viewport.child as SizedBox;
      expect(stack.width, size * 3 - 2 * group.overlap);
      expect(stack.height, size);
    }
  });

  test('avatar status labels and count contrast survive theme changes', () {
    const badge = ArcaneAvatarBadge.count(27);
    expect(
      const ArcaneAvatar(
        initials: 'mr',
        showStatus: true,
        badge: badge,
      ).semantics,
      'mr, 27',
    );
    expect(const ArcaneAvatarBadge.busy().semantics, 'Busy');
    expect(const ArcaneAvatarBadge.offline().semantics, 'Offline');
    expect(const ArcaneAvatarBadge.away().semantics, 'Away');
    const custom = ArcaneAvatar(
      showStatus: true,
      statusColor: Color(0xffff0000),
    );
    for (final theme in ArcaneTheme.presets) {
      final colors = theme.colors;
      expect(custom.status!.fill(colors), 0xffff0000);
      expect(
        contrastRatio(badge.fill(colors), badge.ink(colors)),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  test('presence and count badges contrast with every theme surface', () {
    final failures = <String>[];
    for (final theme in ArcaneTheme.presets) {
      for (final dark in [false, true]) {
        for (final highContrast in [false, true]) {
          final colors = theme
              .preferences(dark: dark, highContrast: highContrast)
              .colors;
          for (final badge in const [
            ArcaneAvatarBadge.online(),
            ArcaneAvatarBadge.away(),
            ArcaneAvatarBadge.busy(),
            ArcaneAvatarBadge.offline(),
            ArcaneAvatarBadge.count(12),
          ]) {
            final fill = badge.fill(colors);
            final ratio = contrastRatio(fill, colors.surface);
            if (ratio < 3 || contrastRatio(fill, colors.background) < 3) {
              failures.add(
                '${theme.name} dark=$dark contrast=$highContrast ${badge.semantics} ${ratio.toStringAsFixed(2)}',
              );
            }
            if (badge.content != null) {
              expect(
                contrastRatio(fill, badge.ink(colors)),
                greaterThanOrEqualTo(4.5),
              );
            }
          }
          expect(
            const ArcaneAvatarBadge(color: Color(0xff112233)).fill(colors),
            0xff112233,
          );
        }
      }
    }
    expect(failures, isEmpty);
  });

  test('avatar rejects ambiguous sources and invalid dimensions', () {
    expect(
      () => ArcaneAvatar(
        imageUrl: 'https://example.org',
        imageBytes: Uint8List(0),
      ),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => ArcaneAvatarGroup(avatars: [], overlap: -1),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => ArcaneAvatarGroup(avatars: [], maxVisible: -1),
      throwsA(isA<AssertionError>()),
    );
    expect(() => ArcaneAvatarBadge.count(-1), throwsA(isA<AssertionError>()));
    expect(
      () => ArcaneAvatarBadge.online(size: 0),
      throwsA(isA<AssertionError>()),
    );
  });
}
