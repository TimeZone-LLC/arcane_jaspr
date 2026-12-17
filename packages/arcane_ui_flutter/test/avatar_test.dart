import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Neon initials retain intrinsic widths and overlap by 12 px', (
    tester,
  ) async {
    final theme = a.ArcaneTheme(
      'Neon',
      columns: a.ArcaneTheme.grid,
      controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.neon),
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff059669)),
    );
    await tester.pumpWidget(
      ArcaneApp(
        child: a.Theme(
          data: theme,
          child: const a.Center(
            child: a.ArcaneAvatarGroup.toRight(
              avatars: [
                a.ArcaneAvatar(initials: 'AB'),
                a.ArcaneAvatar(initials: 'C'),
                a.ArcaneAvatar(initials: 'EF'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rects =
        tester
            .widgetList<ClipOval>(find.byType(ClipOval))
            .map((oval) => tester.getRect(find.byWidget(oval)))
            .toList()
          ..sort((a, b) => a.left.compareTo(b.left));
    expect(rects, hasLength(3));
    expect(rects[0].height, closeTo(27.6, 1));
    expect(rects[1].width, lessThan(rects[0].width));
    expect(rects[0].right - rects[1].left, closeTo(12, .01));
    expect(rects[1].right - rects[2].left, closeTo(12, .01));
    expect(find.bySemanticsLabel('AB'), findsOneWidget);
  });
}
