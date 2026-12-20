import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/button_face.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final colors = a.Palette.fromSeed(
    const a.ThemeSeed(
      primary: 0xff006b80,
      background: 0xff042a2a,
      isDark: true,
    ),
  );
  final roles = colors.roles!;
  a.Theme themed(a.ButtonStyleId style, a.Widget child) => a.Theme(
    data: a.ArcaneTheme(
      style.name,
      columns: a.ArcaneTheme.grid,
      colors: colors,
      controls: a.ControlConfig(buttonStyle: style),
    ),
    child: child,
  );

  testWidgets('ASCII alerts paint square frames in their own tone', (
    tester,
  ) async {
    await tester.pumpWidget(
      ArcaneApp(
        child: themed(
          a.ButtonStyleId.ascii,
          const a.Collection(
            children: [
              a.ArcaneAlert.info(title: 'Heads up', message: 'Preview'),
              a.ArcaneAlert.success(
                title: 'Published',
                variant: a.AlertStyle.accent,
              ),
            ],
          ),
        ),
      ),
    );
    final frames = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.foregroundPainter)
        .whereType<TerminalFrame>();
    expect(frames.map((frame) => frame.ink), [
      Color(roles.primary),
      Color(roles.success),
    ]);
    expect(frames.every((frame) => frame.square && !frame.primary), isTrue);
    expect(find.bySemanticsLabel(RegExp('[┌┐└┘]')), findsNothing);
  });

  testWidgets('stacked alerts preserve fractional CSS line heights', (
    tester,
  ) async {
    // Original panels at 1x, including the 16px gap between the two alerts.
    // Explicit breaks reproduce the mobile line counts with the test font.
    for (final (style, lines, height) in [
      (a.ButtonStyleId.ascii, 3, 323.125),
      (a.ButtonStyleId.neon, 2, 241.5625),
      (a.ButtonStyleId.neucomic, 3, 266.4375),
      (a.ButtonStyleId.neubrutalism, 1, 181.1875),
      (a.ButtonStyleId.win95, 1, 175.9375),
      (a.ButtonStyleId.shadcn, 1, 154.0),
      (a.ButtonStyleId.minimalism, 1, 154.0),
    ]) {
      final message = List.filled(lines, 'Line').join('\n');
      await tester.pumpWidget(
        ArcaneApp(
          child: themed(
            style,
            a.Column(
              children: [
                a.Collection(
                  children: [
                    a.ArcaneAlert.info(title: 'Heads up', message: message),
                    a.ArcaneAlert.success(
                      title: 'Published',
                      message: message,
                      variant: a.AlertStyle.accent,
                    ),
                  ],
                ),
                const a.Text('Next'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Next')).dy,
        closeTo(height, .1),
        reason: style.name,
      );
    }
  });

  test('Win95 toolbar uses the window background and leaves panels clear', () {
    final theme = themed(a.ButtonStyleId.win95, const a.Text('test'));
    final context = a.BuildContext(
      (type) => type == a.Theme ? theme : null,
      services: a.PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    const actions = [a.Button.secondary(label: 'Back')];
    final bar =
        const a.ArcaneToolbar(children: actions).build(context) as a.Container;
    final panel =
        const a.ButtonPanel(children: actions).build(context) as a.Container;
    expect(roles.background, isNot(roles.card));
    final command = (bar.child as a.Wrap).children.single as a.Button;
    expect(a.ArcaneToolbar.isCommand(command), isTrue);
    expect(a.ArcaneToolbar.isCommand(actions.first), isFalse);
    expect(command.label, actions.first.label);
    expect(command.variant, actions.first.variant);
    expect(bar.decoration!.color!.value, roles.background);
    expect(bar.decoration!.border!.color.value, roles.border);
    expect(panel.decoration!.color, isNull);
  });
}
