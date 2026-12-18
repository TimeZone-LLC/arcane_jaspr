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
