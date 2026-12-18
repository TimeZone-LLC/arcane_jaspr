import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/visible_animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Shadcn loading opacity matches both halves of the CSS pulse', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ArcaneApp(
        child: a.Theme(
          data: a.ArcaneTheme(
            'Shadcn',
            columns: a.ArcaneTheme.grid,
            controls: a.ControlConfig(buttonStyle: a.ButtonStyleId.shadcn),
          ),
          child: a.ArcaneSkeleton.line(width: 160),
        ),
      ),
    );
    await tester.pump();
    final pulse = tester.widget<FadeTransition>(
      find.descendant(
        of: find.byType(VisibleTickerMode),
        matching: find.byType(FadeTransition),
      ),
    );
    await tester.pump(const Duration(milliseconds: 330));
    expect(pulse.opacity.value, closeTo(.883, .001));
    await tester.pump(const Duration(milliseconds: 1010));
    expect(pulse.opacity.value, closeTo(.624, .001));
  });
}
