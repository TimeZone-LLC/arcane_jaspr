import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (id, palette, dark) in [
    ('neon', 'green', true),
    ('neon', 'green', false),
    for (final p in ['charcoal', 'slate', 'cream', 'midnight', 'teal'])
      ('shadcn', p, false),
  ]) {
    testWidgets(
      '$id $palette dark=$dark picker focus stands out against its fill',
      (tester) async {
        final style = originalStyles.firstWhere(
          (s) => s.id == id && s.palette == palette,
        );
        final theme = style.themeFor(dark).preferences(dark: dark);
        final tokens = theme.colors.roles!;
        final inline = id == 'neon';
        final fill = inline
            ? (dark ? 0xff6b6b6b : 0xffefefef)
            : tokens.background;
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: theme,
              child: a.Center(
                child: a.ArcaneDatePicker.controlled(
                  label: 'Date',
                  displayText: 'April',
                  value: DateTime(2026, 4, 24),
                  onToggle: () {},
                  onClear: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final rings = find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.position == DecorationPosition.foreground &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).border != null,
        );
        void checkRing() {
          final decorated = tester.widget<DecoratedBox>(rings);
          final border =
              (decorated.decoration as BoxDecoration).border! as Border;
          final ink = border.top.color.toARGB32();
          expect(a.contrastRatio(ink, fill), greaterThanOrEqualTo(3));
          if (a.contrastRatio(tokens.ring, fill) >= 3) expect(ink, tokens.ring);
        }

        expect(rings, findsNothing);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        checkRing();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        checkRing();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        expect(rings, findsNothing);
      },
    );
  }
}
