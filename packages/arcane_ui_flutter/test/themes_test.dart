import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;

import 'package:flutter/services.dart';
import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter/material.dart'
    show Theme, LinearProgressIndicator, CircularProgressIndicator;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// Keep the default appearance on screen for the geometry and golden checks.
Future<void> checkAppearances(
  WidgetTester tester,
  a.ArcaneTheme theme,
  Key key,
  a.Widget child,
) async {
  final services = a.PlatformServices();
  for (final (mode, appearance) in [
    ('dark', theme.preferences(dark: true)),
    ('high contrast', theme.preferences(highContrast: true)),
    (
      'dark with high contrast',
      theme.preferences(dark: true, highContrast: true),
    ),
    ('default', theme),
  ]) {
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ArcaneApp(
          services: services,
          child: a.Theme(data: appearance, child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scheme = Theme.of(tester.element(find.byType(RichText).first))
        .colorScheme;
    final reason = '${theme.name} $mode $key';
    expect(scheme.surface, Color(appearance.colors.surface), reason: reason);
    expect(scheme.primary, Color(appearance.colors.accent), reason: reason);
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: reason,
    );
  }
}

/// A fresh Windows host can supply review images before a reference set
/// exists. Keep geometry and accessibility checks active on every desktop.
Future<void> checkImage(WidgetTester tester, Key key, String name) async {
  final target = Platform.operatingSystem;
  final finder = find.byKey(key);
  if (Platform.isWindows ||
      Platform.environment['ARCANE_CAPTURE_THEMES'] == '1') {
    final boundary = tester.renderObject<RenderRepaintBoundary>(finder);
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        final png = (await image.toByteData(format: ImageByteFormat.png))!;
        final file = File('build/theme-review/$target/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(
          png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        );
      } finally {
        image.dispose();
      }
    });
  }
  if (Platform.isWindows &&
      !autoUpdateGoldenFiles &&
      !Directory('test/goldens/windows').existsSync()) {
    return;
  }
  await expectLater(finder, matchesGoldenFile('goldens/$target/$name.png'));
}

// These fixtures were drawn on macOS 27. The macOS 26 runner differs on
// 0.11–0.32% of pixels across the 32 images. Keep a strict size check and
// preserve actual and difference images even within the cross-version limit.
class _MacOS26Comparator extends LocalFileComparator {
  _MacOS26Comparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    try {
      if (result.passed) return true;
      final details = await generateFailureOutput(result, golden, basedir);
      if (result.diffPercent > 0.0035) throw TestFailure(details);
      return true;
    } finally {
      result.dispose();
    }
  }
}

void main() {
  if (Platform.isMacOS &&
      Platform.operatingSystemVersion.startsWith('Version 26.')) {
    final comparator = goldenFileComparator as LocalFileComparator;
    goldenFileComparator = _MacOS26Comparator(
      comparator.basedir.resolve('themes_test.dart'),
    );
  }
  testWidgets(
    'nested theme changes keep the child mounted and refresh brightness',
    (tester) async {
      final services = a.PlatformServices();
      final child = a.Builder(builder: (c) => a.Text(c.brightnessClass));
      Future<void> show(a.Brightness brightness) async {
        await tester.pumpWidget(
          ArcaneApp(
            services: services,
            child: a.ArcaneThemeProvider(
              theme: a.ArcaneTheme.ascii,
              child: a.ArcaneThemeProvider(
                theme: a.ArcaneTheme.shadcn,
                brightness: brightness,
                child: child,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(a.Brightness.light);
      final element = tester.element(find.text('light'));
      expect(Theme.of(element).colorScheme.surface, const Color(0xffffffff));
      await show(a.Brightness.dark);
      expect(tester.element(find.text('dark')), same(element));
      expect(
        Theme.of(element).colorScheme.surface,
        Color(a.Palette.dark.surface),
      );
    },
  );

  testWidgets('progress uses legible defaults and honors explicit colors', (
    tester,
  ) async {
    final theme = a.ArcaneTheme.presets.firstWhere(
      (t) => t.name == 'Neubrutalism',
    );
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Theme(
          data: theme.preferences(reduceMotion: true),
          child: const a.Collection(
            children: [
              a.ArcaneLoadingSpinner(),
              a.ArcaneCircularProgress(value: .5),
              a.ProgressBar(value: .5),
              a.ArcaneProgressBar.standard(value: .5),
              a.ProgressBar(
                value: .5,
                indicatorColor: 0x80123456,
                trackColor: 0xff776655,
              ),
              a.ArcaneCircularProgress(
                value: .5,
                fillColor: a.Color(0x80123456),
                trackColor: a.Color(0xff776655),
              ),
            ],
          ),
        ),
      ),
    );
    final circles = tester
        .widgetList<CircularProgressIndicator>(
          find.byType(CircularProgressIndicator),
        )
        .toList();
    final bars = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .toList();
    for (final widgets in [circles, bars]) {
      expect(widgets, hasLength(3));
      for (final w in widgets.take(2)) {
        expect(w.color, const Color(0xff887025));
        expect(w.backgroundColor, const Color(0xffdbdbdb));
      }
      expect(widgets.last.color, const Color(0x80123456));
      expect(widgets.last.backgroundColor, const Color(0xff776655));
    }
  });
  testWidgets('host resolves type roles and themed decoration radii', (
    tester,
  ) async {
    const theme = a.ArcaneTheme(
      'Reading',
      columns: a.ArcaneTheme.grid,
      fonts: a.FontConfig(sans: 'Atlas', heading: 'Lato', mono: 'Courier'),
      radii: a.RadiusConfig.dense(),
    );
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.Theme(
          data: theme.preferences(dark: true),
          child: const a.Container(
            decoration: a.BoxDecoration(
              borderRadius: a.Radius.xs,
              color: a.Color(0xff123456),
            ),
            child: a.Collection(
              children: [
                a.Text('Body'),
                a.Text.heading('Title'),
                a.Text.code('Source'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final row in {
      'Body': 'Atlas',
      'Title': 'Lato',
      'Source': 'Courier',
    }.entries) {
      expect(
        tester.widget<Text>(find.text(row.key)).style?.fontFamily,
        row.value,
      );
    }
    final boxes = tester
        .widgetList<Container>(find.byType(Container))
        .map((w) => w.decoration)
        .whereType<BoxDecoration>();
    expect(
      boxes.singleWhere((d) => d.color == const Color(0xff123456)).borderRadius,
      BorderRadius.circular(2),
    );
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // The default test font paints solid squares. Use the same SDK font
    // fixtures for each family to isolate the theme from installed fonts.
    final sdk = Platform.environment['FLUTTER_ROOT']!;
    final directory = '$sdk/bin/cache/artifacts/material_fonts';
    final icons = FontLoader('packages/arcane_ui_flutter/ArcaneLucide');
    icons.addFont(
      File('lib/fonts/lucide.ttf').readAsBytes().then(ByteData.sublistView),
    );
    await icons.load();
    final material = FontLoader('MaterialIcons');
    material.addFont(
      File('$directory/MaterialIcons-Regular.otf')
          .readAsBytes()
          .then(ByteData.sublistView),
    );
    await material.load();
    for (final family in ['Roboto', 'serif', 'monospace', 'sans-serif']) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        final font = File('$directory/Roboto-$weight.ttf');
        loader.addFont(font.readAsBytes().then(ByteData.sublistView));
      }
      await loader.load();
    }
  });
  for (final theme in a.ArcaneTheme.presets) {
    testWidgets('${theme.name} avatar shapes, presence and overflow', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 152);
      addTearDown(tester.view.reset);
      const key = ValueKey('avatars');
      await checkAppearances(
        tester,
        theme,
        key,
        a.Container(
          width: 375,
          padding: const a.EdgeInsets.all(16),
          child: a.Column(
            crossAxisAlignment: a.CrossAxisAlignment.start,
            spacing: 16,
            children: [
              a.ArcaneAvatarGroup(
                avatars: [
                  a.ArcaneAvatar.circle(
                    initials: 'MC',
                    size: a.AvatarSize.lg,
                    badge: const a.ArcaneAvatarBadge.online(),
                    onTap: () {},
                  ),
                  const a.ArcaneAvatar.rounded(
                    initials: 'AR',
                    size: a.AvatarSize.lg,
                    badge: a.ArcaneAvatarBadge.away(),
                  ),
                  const a.ArcaneAvatar.square(
                    initials: 'KL',
                    size: a.AvatarSize.lg,
                    badge: a.ArcaneAvatarBadge.offline(),
                  ),
                  const a.ArcaneAvatar.circle(
                    initials: 'SE',
                    size: a.AvatarSize.lg,
                    badge: a.ArcaneAvatarBadge.busy(),
                  ),
                  a.ArcaneAvatar.circle(
                    initials: 'JS',
                    size: a.AvatarSize.xl,
                    borderColor: a.Color(theme.colors.ink),
                    badge: const a.ArcaneAvatarBadge.count(12),
                  ),
                  const a.ArcaneAvatar(),
                ],
                maxVisible: 6,
              ),
              const a.ArcaneAvatarGroup.toRight(
                maxVisible: 3,
                overlap: 8,
                avatars: [
                  a.ArcaneAvatar(initials: 'MC'),
                  a.ArcaneAvatar(initials: 'AR'),
                  a.ArcaneAvatar(initials: 'KL'),
                  a.ArcaneAvatar(initials: 'SE'),
                  a.ArcaneAvatar(initials: 'JS'),
                ],
              ),
            ],
          ),
        ),
      );
      final name = theme.name.toLowerCase().replaceAll(' ', '_');
      await checkImage(tester, key, '${name}_avatars');
    });

    testWidgets('${theme.name} menu and notification surfaces', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 504);
      addTearDown(tester.view.reset);
      const key = ValueKey('overlays');
      await checkAppearances(
        tester,
        theme,
        key,
        a.SizedBox(
          width: 375,
          child: a.Padding(
            padding: const a.EdgeInsets.all(16),
            child: a.Column(
              mainAxisSize: a.MainAxisSize.max,
              crossAxisAlignment: a.CrossAxisAlignment.start,
              children: [
                a.ArcaneDropdownMenu(
                  initiallyOpen: true,
                  width: 300,
                  trigger: a.Button.outline(
                    label: 'Project',
                    icon: a.ArcaneIcon.layers(),
                  ),
                  items: [
                    const a.MenuItemLabel(label: 'Options'),
                    a.MenuItemAction(
                      label: 'Edit review',
                      description: 'Change the title',
                      icon: a.ArcaneIcon.pencil(),
                      onSelect: () {},
                    ),
                    const a.MenuItemSeparator(),
                    a.MenuItemCheckbox(
                      label: 'Pin schedule',
                      checked: true,
                      onChanged: (_) {},
                    ),
                    a.MenuItemSubmenu(
                      label: 'Review cadence',
                      children: [
                        a.MenuItemAction(label: 'Weekly', onSelect: () {}),
                      ],
                    ),
                  ],
                ),
                const a.ArcaneToast(
                  title: 'Project saved',
                  message: 'The new title is ready.',
                  duration: 0,
                  variant: a.ToastVariant.success,
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getBottomLeft(find.text('Review cadence')).dy,
        lessThan(tester.getTopLeft(find.text('Project saved')).dy),
      );
      final name = theme.name.toLowerCase().replaceAll(' ', '_');
      await checkImage(tester, key, '${name}_overlays');
    });

    testWidgets('${theme.name} feedback and field validation', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 400);
      addTearDown(tester.view.reset);
      const key = ValueKey('feedback');
      await checkAppearances(
        tester,
        theme,
        key,
        a.Padding(
          padding: const a.EdgeInsets.all(16),
          child: a.Column(
            crossAxisAlignment: a.CrossAxisAlignment.stretch,
            mainAxisSize: a.MainAxisSize.max,
            spacing: 16,
            children: [
              a.ArcaneAlert.warning(
                title: 'Review pending',
                message: 'Choose a title before sharing this note.',
                action: a.Button.outline(
                  label: 'Use project name',
                  onPressed: () {},
                ),
                dismissible: true,
              ),
              const a.ArcaneFormField(
                orientation: a.FieldOrientation.responsive,
                children: [
                  a.ArcaneFieldLabel('Review name', required: true),
                  a.ArcaneFieldContent(
                    children: [
                      a.TextInput(value: 'Q1'),
                      a.ArcaneFieldDescription('Use 3 to 40 characters.'),
                      a.ArcaneFieldError('Add more characters'),
                    ],
                  ),
                ],
              ),
              a.Wrap(
                crossAxisAlignment: a.WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  const a.ArcaneStatusBadge.warning('Pending'),
                  const a.ArcaneStatusBadge.successSolid('Approved'),
                  a.ArcaneStatusBadge.outline(
                    'Draft',
                    icon: a.ArcaneIcon.pencil(size: a.IconSize.sm),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      final center = tester.getCenter(find.text('Pending')).dy;
      for (final label in ['Approved', 'Draft']) {
        expect(
          tester.getCenter(find.text(label)).dy,
          closeTo(center, 1),
          reason: 'The three badges should fit on one row at 375 pixels',
        );
      }
      final name = theme.name.toLowerCase().replaceAll(' ', '_');
      await checkImage(tester, key, '${name}_feedback');
    });
    testWidgets('${theme.name} controls retain their visual treatment', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 480);
      addTearDown(tester.view.reset);
      const key = ValueKey('capture');
      await checkAppearances(
        tester,
        theme,
        key,
        a.Padding(
          padding: const a.EdgeInsets.all(16),
          child: a.Column(
            crossAxisAlignment: a.CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              const a.Text('Overview', heading: true),
              a.Card(
                child: a.Collection(
                  gap: 12,
                  children: [
                    const a.Text('Sessions'),
                    const a.Text('2 completed', muted: true),
                    const a.ProgressBar(value: .2),
                    a.Button.primary(label: 'Add session', onPressed: () {}),
                    a.Button.outline(label: 'Reset', onPressed: () {}),
                    const a.Button(label: 'Save', disabled: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      final name = theme.name.toLowerCase().replaceAll(' ', '_');
      await checkImage(tester, key, name);
    });
  }
}
