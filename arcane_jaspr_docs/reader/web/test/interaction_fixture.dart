// Client fixture for test/interactions.cjs, independent of the reader build.
import 'package:arcane_docs/original_styles.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/client.dart';

void main() {
  Jaspr.initializeApp();
  final seen = <String>{};
  runApp(
    ArcaneApp(
      child: a.Theme(
        data: a.ArcaneTheme.neubrutalism,
        child: a.Column(
          children: [
            for (final style in originalStyles)
              if (seen.add(style.id))
                a.Theme(
                  data: style.theme,
                  child: a.Column(
                    children: [
                      a.Button(
                        id: style.id,
                        label: style.name,
                        onPressed: () {},
                      ),
                      a.Button(
                        id: '${style.id}-disabled',
                        label: 'Disabled',
                        disabled: true,
                      ),
                      a.Card(
                        ariaLabel: '${style.id}-card',
                        onTap: () {},
                        child: const a.Text('Card'),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    ),
  );
}
