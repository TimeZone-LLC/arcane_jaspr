import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/src/scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'ASCII keeps the full 58-cell heading at phone and desktop widths',
    (tester) async {
      for (final width in [283.0, 338.0, 672.0]) {
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Center(
              child: a.SizedBox(
                width: width,
                child: const a.AsciiHeading(
                  'ASCII',
                  showcase: true,
                  palette: a.AsciiPalette.deepSpace,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final title = find.byType(NativeArt);
        final art = tester.widget<NativeArt>(title).art;
        final lettering = art.lettering!;
        expect(lettering.columns, 58);
        expect(lettering.rows, hasLength(8));
        expect(lettering.rows.every((row) => row.join().length == 58), isTrue);
        expect(lettering.rows.first.first, '  ██████  ');
        expect(lettering.rows.last.last, '  ▀▀▀▀▀▀▀▀▀▀');
        expect(lettering.inks.toSet(), hasLength(5));
        expect(
          tester.getSize(title).height,
          closeTo(width * 1.5 / 58 * .93 * 8, .1),
        );
        expect(find.bySemanticsLabel('ASCII'), findsOneWidget);
      }
    },
  );

  for (final style in a.ButtonStyleId.values) {
    testWidgets(
      '${style.name} page controls activate by page number without splash',
      (tester) async {
        final events = <int>[];
        final theme = a.ArcaneTheme(
          style.name,
          columns: a.ArcaneTheme.grid,
          colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
          controls: a.ControlConfig(buttonStyle: style),
        );
        await tester.pumpWidget(
          ArcaneApp(
            child: a.Theme(
              data: theme,
              child: a.Center(
                child: a.SizedBox(
                  width: 280,
                  child: a.ArcanePagination(
                    currentPage: 2,
                    totalPages: 8,
                    onPageChange: events.add,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final buttons = find.byType(TextButton);
        expect(buttons, findsNWidgets(10));
        for (final button in tester.widgetList<TextButton>(buttons)) {
          expect(button.style!.splashFactory, NoSplash.splashFactory);
        }
        await tester.tap(find.text('3'));
        await tester.pumpAndSettle();
        expect(events, [3]);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
