import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart' as f;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('migrated presses run once before links, validation and reset', (
    tester,
  ) async {
    final log = <String>[];
    final services = a.PlatformServices()
      ..register(a.Operation.open, (uri) {
        log.add(uri.toString());
        return const a.Result<void>.success(null);
      });
    await tester.pumpWidget(
      ArcaneApp(
        services: services,
        child: a.ArcaneFormProvider(
          initialValues: const {'title': 'Original'},
          validator: (data) => {
            'title': data['title'] == '' ? 'Missing' : null,
          },
          onSubmit: (data) => log.add('submit ${data['title']}'),
          builder: (state) => a.ArcaneForm(
            showActions: false,
            children: [
              a.Button.link(
                label: 'Guide',
                href: '/guide',
                onPressed: () => log.add('visit'),
                preserveDefaultAction: true,
                onNavigate: (uri) => log.add(uri.toString()),
              ),
              a.IconButton.primary(
                icon: a.ArcaneIcon.save(),
                tooltip: 'Edit',
                href: '/edit',
                preserveDefaultAction: true,
                onPressed: () => log.add('edit'),
                onNavigate: (uri) => log.add(uri.toString()),
              ),
              a.Fab(
                icon: a.ArcaneIcon.plus(),
                label: 'Add',
                href: 'https://example.org/add',
                onPressed: () => log.add('add'),
                preserveDefaultAction: true,
              ),
              a.Button(
                label: 'Empty',
                onPressed: () => state.setValue('title', ''),
              ),
              a.Button.primary(
                label: 'Save',
                type: a.ButtonType.submit,
                preserveDefaultAction: true,
                onPressed: () => log.add('press'),
              ),
              a.Button.secondary(
                label: 'Restore',
                type: a.ButtonType.reset,
                preserveDefaultAction: true,
                onPressed: () => log.add('clear'),
              ),
              a.Button(
                label: 'Blocked',
                type: a.ButtonType.submit,
                disabled: true,
                preserveDefaultAction: true,
                onPressed: () => log.add('blocked'),
              ),
              a.Text(state.errors['title'] ?? 'Ready'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> press(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await press('Guide');
    await tester.tap(find.text(a.ArcaneIcon.save().character));
    await tester.pumpAndSettle();
    await press('Add');
    await press('Empty');
    await press('Save');
    expect(find.text('Missing'), findsOneWidget);
    await press('Restore');
    expect(find.text('Ready'), findsOneWidget);
    await press('Save');
    await press('Blocked');
    expect(log, [
      'visit',
      '/guide',
      'edit',
      '/edit',
      'add',
      'https://example.org/add',
      'press',
      'clear',
      'press',
      'submit Original',
    ]);
  });

  testWidgets('catalogue icons preserve size, tint and optional names', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ArcaneApp(
        child: a.Column(
          children: [
            a.Icon.catalogue(a.ArcaneIcon.check, label: 'Approved'),
            a.Icon.catalogue(
              a.ArcaneIcon.save,
              size: a.IconSize.xl,
              tint: a.Color(0xff334455),
            ),
            a.Icon('X', label: 'Close', size: 18),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Approved'), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    final check = a.ArcaneIcon.check().character;
    final save = a.ArcaneIcon.save().character;
    expect(find.bySemanticsLabel(save), findsNothing);
    final named = tester.widget<f.Text>(find.text(check));
    expect(named.style!.fontFamily, 'packages/arcane_ui_flutter/ArcaneLucide');
    expect(named.style!.fontSize, 20);
    final decorative = tester.widget<f.Text>(find.text(save));
    expect(decorative.style!.fontSize, 32);
    expect(decorative.style!.color, const f.Color(0xff334455));
    final plain = tester.widget<f.Text>(find.text('X'));
    expect(plain.style!.fontFamily, isNull);
    expect(plain.style!.fontSize, 18);
  });

  testWidgets(
    'button destinations use the registered route or platform opener once',
    (tester) async {
      final visits = <String>[];
      final services = a.PlatformServices()
        ..register(a.Operation.open, (uri) {
          visits.add('$uri');
          return const a.Result<void>.success(null);
        });
      await tester.pumpWidget(
        ArcaneApp(
          services: services,
          child: a.Collection(
            children: [
              a.Button.primary(
                id: 'guide',
                label: 'Guide',
                href: '/start',
                onNavigate: (uri) => visits.add('$uri'),
              ),
              const a.Button.outline(
                label: 'External',
                href: 'https://example.org/docs',
              ),
              const a.Button.link(
                label: 'Busy',
                loading: true,
                href: 'https://example.org/docs',
              ),
              const a.Button(label: 'Unknown route', href: '/start'),
              a.Button(
                label: 'Override',
                href: '/unused',
                onPressed: () => visits.add('override'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Guide')),
        isSemantics(isLink: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.text('Unknown route')),
        isSemantics(hasTapAction: false),
      );
      for (final label in [
        'Guide',
        'External',
        'Loading…',
        'Unknown route',
        'Override',
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(visits, ['/start', 'https://example.org/docs', 'override']);
    },
  );

  testWidgets('form buttons validate changes and reset values and errors', (
    tester,
  ) async {
    final accepted = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.ArcaneFormProvider(
          initialValues: const {'title': 'Original'},
          validator: (data) => {
            'title': data['title'] == '' ? 'Missing title' : null,
          },
          onSubmit: (data) => accepted.add(data['title'] as String),
          builder: (form) => a.ArcaneForm(
            children: [
              a.Text(form.errors['title'] ?? form.values['title'] as String),
              a.Button(
                label: 'Empty',
                onPressed: () => form.setValue('title', ''),
              ),
              const a.Button.secondary(
                label: 'Restore',
                type: a.ButtonType.reset,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> press(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await press('Empty');
    await press('Submit');
    expect(find.text('Missing title'), findsOneWidget);
    expect(accepted, isEmpty);
    await press('Restore');
    expect(find.text('Original'), findsOneWidget);
    await press('Submit');
    expect(accepted, ['Original']);
  });
}
