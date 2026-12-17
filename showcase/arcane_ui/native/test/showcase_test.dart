import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart' as system;

import 'package:flutter_test/flutter_test.dart';
import 'package:arcane_native/main.dart' as host;
import 'package:flutter/material.dart' as f;
import 'package:arcane_app/app.dart';
import 'package:arcane_app/cover.dart';
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_test/arcane_ui_test.dart';

class FlutterDriver implements Driver {
  final WidgetTester tester;
  FlutterDriver(this.tester);
  @override
  Future<void> press(String label) async {
    final text = find.text(label).first;
    final button = find.ancestor(
      of: text,
      matching: find.bySubtype<f.ButtonStyleButton>(),
    );
    final target = button.evaluate().isEmpty ? text : button.first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  @override
  Future<void> edit(String label, String value) async {
    final target = find.byWidgetPredicate(
      (widget) =>
          widget is f.TextField && widget.decoration?.labelText == label,
    );
    await tester.enterText(
      target.evaluate().isEmpty ? find.byType(f.TextField).last : target.first,
      value,
    );
    await tester.pumpAndSettle();
  }

  @override
  Future<void> expectText(String value) async =>
      expect(find.text(value), findsWidgets);
}

Future<void> activateWithKeyboard(WidgetTester tester, Finder label) async {
  await tester.ensureVisible(label);
  f.Focus.of(tester.element(label)).requestFocus();
  await tester.pumpAndSettle();
  expect(f.Focus.of(tester.element(label)).hasPrimaryFocus, isTrue);
  await tester.sendKeyEvent(system.LogicalKeyboardKey.enter);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'catalogue checkboxes and switches reflect accepted changes only',
    (tester) async {
      final requests = <bool>[];
      await tester.pumpWidget(
        ArcaneApp(services: memoryServices(), child: approvalFlags(requests)),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      void check(bool approved) {
        expect(
          tester.widget<f.Checkbox>(find.byType(f.Checkbox)).value,
          approved,
        );
        expect(tester.widget<f.Switch>(find.byType(f.Switch)).value, !approved);
      }

      for (final approved in [false, true]) {
        await driver.press('Mark ready');
        await driver.press('Edit');
        check(approved);
        await driver.press('Apply changes');
        check(!approved);
      }
      expect(requests, [true, false, false, true]);
    },
  );

  testWidgets('catalogue choices wait for the parent to accept a request', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: approvalOptions(events)),
    );
    await tester.pumpAndSettle();
    final driver = FlutterDriver(tester);
    List<int?> selection() => tester
        .widgetList<f.RadioGroup<int>>(find.byType(f.RadioGroup<int>))
        .map((group) => group.groupValue)
        .toList();
    await driver.press('Publish');
    await driver.press('Team');
    expect(events, ['publish', 'Team']);
    expect(selection(), [null, 0]);
    await driver.press('Approve');
    expect(selection(), [null, 1]);
    await driver.press('Clear choice');
    expect(selection(), [null, null]);
    await tester.tap(find.bySemanticsLabel('Rate 4 out of 5'));
    await tester.pumpAndSettle();
    expect(events, ['publish', 'Team', 'rated 4']);
  });

  testWidgets('album shelf scrolls, reports hover and opens the last card', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      ArcaneApp(
        services: memoryServices(),
        child: photoShelf(reviewCover.src!, events),
      ),
    );
    await tester.pumpAndSettle();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const f.Offset(700, 500));
    addTearDown(mouse.removePointer);
    final first = find.text('Lake');
    await mouse.moveTo(tester.getCenter(first));
    await tester.pump();
    await mouse.moveTo(const f.Offset(700, 500));
    await tester.pump();
    expect(events, ['Lake true', 'Lake false']);
    final last = find.text('Cliffs');
    expect(tester.getCenter(last).dx, greaterThan(320));
    await tester.drag(first, const f.Offset(-560, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(last).dx, lessThan(320));
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(events, ['Lake true', 'Lake false', 'Open Cliffs']);
  });

  testWidgets('lost record recovers to a table and keeps sibling actions', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: MissingRecordProbe(events)),
    );
    await tester.pumpAndSettle();
    final driver = FlutterDriver(tester);
    await driver.expectText('Saved records');
    await driver.expectText('Bad state: Unknown record');
    await driver.press('Show saved');
    expect(find.text('Lost record'), findsNothing);
    await driver.expectText('Photos');
    await driver.expectText('12');
    expect(tester.getSize(find.text('Wide')), const f.Size(80, 40));
    expect(tester.getSize(find.text('Square')), const f.Size(60, 60));
    final delete = find.byTooltip('Delete');
    expect(tester.getCenter(delete).dx, greaterThan(700));
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await driver.press('Add record');
    expect(events, ['#/saved', 'delete', 'add']);
  });

  testWidgets('duplicate FAQ questions keep their answers when reordered', (
    tester,
  ) async {
    final changes = <int>[];
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: GuideProbe(changes)),
    );
    await tester.pumpAndSettle();
    await exerciseGuide(FlutterDriver(tester));
    expect(changes, [1]);
    expect(find.text('In shared storage'), findsNothing);
    // The summary excludes nested focus targets. Focus the enclosing button.
    final summaries = find.ancestor(
      of: find.text('Where is my draft?'),
      matching: find.byType(f.ExcludeFocus),
    );
    await activateWithKeyboard(tester, summaries.first);
    expect(find.text('In shared storage'), findsOneWidget);
    expect(find.text('On this device'), findsOneWidget);
    await activateWithKeyboard(tester, summaries.last);
    expect(find.text('On this device'), findsNothing);
    expect(find.text('In shared storage'), findsOneWidget);
  });

  testWidgets('routed links follow the latest record in an open panel', (
    tester,
  ) async {
    final log = <String>[];
    Future<void> show(int record) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: recordLinksProbe(record, log),
        ),
      );
      await tester.pumpAndSettle();
    }

    final driver = FlutterDriver(tester);
    await show(1);
    await driver.press('Record links');
    await driver.expectText('Review actions');
    await show(2);
    await driver.press('Review entry');
    expect(find.text('Review actions'), findsNothing);
    expect(log, ['2 #/review/2']);
    await driver.press('Override');
    await driver.press('Collapse sidebar');
    await driver.expectText('List');
    await tester.tap(find.byTooltip('Record'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand sidebar'));
    await tester.pumpAndSettle();
    await driver.expectText('All records');
    await driver.press('Edit match');
    await driver.press('Match');
    await driver.press('Review cover');
    expect(log, [
      '2 #/review/2',
      'override',
      '2 #/record/2',
      'edit',
      '2 #/match/2',
      '2 #/preview/2',
    ]);
  });

  testWidgets(
    'dropdown triggers replace form actions while context menus keep them',
    (tester) async {
      final events = <String>[];
      final app = ArcaneApp(
        services: memoryServices(),
        child: menuFormProbe(events),
      );
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      await driver.press('Save record');
      await driver.press('Reset record');
      expect(events, ['submit', 'press', 'reset']);
      await driver.press('Options');
      await driver.press('Inspect');
      expect(events, ['submit', 'press', 'reset', 'inspect']);
    },
  );

  testWidgets('dropdown triggers never execute a destructive child', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: menuTriggerProbe(events)),
    );
    await tester.pumpAndSettle();
    final driver = FlutterDriver(tester);
    Future<void> tap(String name) async {
      final target = find.bySemanticsLabel(name);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    for (final name in ['Delete', 'Add options', 'Create', 'Review']) {
      final before = events.length;
      await tap(name);
      expect(events, hasLength(before), reason: name);
      await driver.press('Archive draft');
      expect(events, List.filled(before + 1, 'archive'));
    }
    await tap('Locked');
    expect(find.text('Archive draft'), findsNothing);
    await tap('More actions');
    await tester.sendKeyEvent(system.LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(events, List.filled(4, 'archive'));
    await tap('More actions');
    await driver.press('Delete draft');
    expect(events, [...List.filled(4, 'archive'), 'delete']);
  });

  for (final hero in [false, true]) {
    testWidgets('announcement dismissal retains the active slide, hero=$hero', (
      tester,
    ) async {
      final events = <String>[];
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: announcementProbe(events, hero: hero),
        ),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      expect(find.text('First story'), findsNothing);
      await driver.press('Stories');
      await driver.expectText('First story');
      await driver.press('2');
      await driver.expectText('Second story');
      await driver.press('Read notes');
      await tester.tap(find.bySemanticsLabel('Dismiss announcement'));
      await tester.pumpAndSettle();
      expect(events, ['visit', 'dismiss']);
      expect(find.text('Release available'), findsNothing);
      await driver.expectText('Second story');
      await driver.press('Stories');
      expect(find.text('Second story'), findsNothing);
    });
  }

  testWidgets(
    'editor dialogs commit email, date, multiple days and cleared time',
    (tester) async {
      final driver = FlutterDriver(tester);
      final results = <String>[];
      Future<void> show(Widget dialog) async {
        await tester.pumpWidget(
          ArcaneApp(services: memoryServices(), child: dialog),
        );
        await tester.pumpAndSettle();
      }

      await show(
        DialogEmail(
          title: 'Contact',
          initialValue: 'old@example.org',
          onConfirm: results.add,
        ),
      );
      final field = tester.widget<f.TextField>(find.byType(f.TextField));
      expect(field.keyboardType, f.TextInputType.emailAddress);
      expect(field.controller!.text, 'old@example.org');
      await driver.edit('Contact', 'new@example.org');
      await driver.press('Done');
      expect(results, ['new@example.org']);

      expect(await calendarDialogScenario(driver, show), [
        DateTime(2026, 12, 12),
        [DateTime(2026, 12, 14)],
        null,
      ]);
    },
  );

  testWidgets(
    'the cover loads the matching resolution as width and density change',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 680);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: const Screen(
            child: ArcaneGallery(
              ariaLabel: 'Artwork',
              tiles: [ArcaneGalleryTile(media: reviewCover)],
            ),
          ),
        ),
      );
      Future<void> check(int width) async {
        await tester.pumpAndSettle();
        final photo = tester.widget<f.Image>(find.byType(f.Image).first);
        expect(photo.semanticLabel, reviewCover.alt);
        final bytes = (photo.image as f.MemoryImage).bytes;
        expect(ByteData.sublistView(bytes).getUint32(16), width);
        expect(ByteData.sublistView(bytes).getUint32(20), width ~/ 3);
      }

      await check(360);
      tester.view.physicalSize = const f.Size(840, 680);
      await check(1080);
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const f.Size(640, 1360);
      await check(1080);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const f.Size(320, 680);
      await check(360);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'confirmation focuses cancellation and only resets on acceptance',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(services: memoryServices(), child: const Showcase()),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      await driver.press('Add session');
      await driver.press('Reset sessions');
      expect(
        f.Focus.of(tester.element(find.text('Cancel'))).hasPrimaryFocus,
        isTrue,
      );
      await tester.sendKeyEvent(system.LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await driver.expectText('1 completed');
      expect(find.text('Reset count'), findsNothing);
      await driver.press('Reset sessions');
      await driver.press('Reset count');
      await driver.expectText('0 completed');
      expect(find.text('Reset count'), findsNothing);
    },
  );

  testWidgets(
    'a standalone alert dismisses once and leaves its parent mounted',
    (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: Column(
            children: [
              const Text('Editor'),
              ArcaneAlertDialog(
                title: 'Saved',
                message: 'Draft saved',
                onDismiss: () => dismissed++,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await FlutterDriver(tester).press('OK');
      expect(find.text('Draft saved'), findsNothing);
      expect(find.text('Editor'), findsOneWidget);
      expect(dismissed, 1);
    },
  );

  testWidgets(
    'record search survives result changes and shrinks a scrolled list',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(services: memoryServices(), child: const Showcase()),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      await driver.press('Gallery');
      await tester.ensureVisible(find.text('Record 1'));
      await tester.pumpAndSettle();
      final position = f.Scrollable.of(tester.element(find.text('Record 1')))
          .position;
      await driver.press('Last record');
      expect(position.pixels, position.maxScrollExtent);
      expect(find.text('Record 10000'), findsOneWidget);
      await driver.press('First record');
      expect(position.pixels, 0);
      position.jumpTo(5200);
      await tester.pumpAndSettle();
      expect(find.text('Record 101'), findsOneWidget);
      await driver.edit('Find a record', '2');
      expect(position.pixels, 0);
      expect(find.text('Record 2'), findsOneWidget);
      await driver.edit('Find a record', '');
      expect(find.text('Record 1'), findsOneWidget);
      final restored = f.Scrollable.of(tester.element(find.text('Record 1')))
          .position;
      expect(restored.maxScrollExtent, 10000 * 52 - 220);
      expect(restored, same(position));
      restored.jumpTo(restored.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(restored.pixels, restored.maxScrollExtent);
      expect(find.text('Record 10000'), findsOneWidget);
      await driver.edit('Find a record', '9876');
      expect(find.text('Record 9876'), findsOneWidget);
      expect(position.pixels, 0);
      await tester.testTextInput.receiveAction(f.TextInputAction.search);
      await tester.pumpAndSettle();
      await driver.expectText('Viewing record 9876');
      await driver.edit('Find a record', '23');
      await driver.press('Open record 230');
      await driver.expectText('Viewing record 230');
      await driver.edit('Find a record', 'missing');
      await driver.expectText('No matching records');
      await driver.press('Show all records');
      expect(find.text('Record 1'), findsOneWidget);
      await driver.edit('Find a record', '23');
      final clear = find.bySemanticsLabel('Clear search');
      await tester.ensureVisible(clear);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(find.text('Record 1'), findsOneWidget);
    },
  );
  testWidgets('host binds state by type and key', (tester) async {
    final log = <String>[];
    Future<void> show(List<String> ids, ArcaneTheme theme) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: probeTree(ids, log, theme),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(['A', 'B'], ArcaneTheme.shadcn);
    await tester.tap(find.text('A 0 ShadCN'));
    await tester.pump();
    await show(['B', 'A'], ArcaneTheme.ascii);
    expect(find.text('A 1 Ascii'), findsOneWidget);
    expect(log.where((e) => e == 'init A'), hasLength(1));
    expect(log, contains('update A'));
    expect(log.where((e) => e == 'dependencies A').length, greaterThan(1));
    await show(['B'], ArcaneTheme.ascii);
    expect(log.where((e) => e == 'dispose A'), hasLength(1));
  });
  testWidgets('native lifecycle reports resumed as active', (tester) async {
    final values = <AppLifecycle>[];
    final subscription = nativeServices().lifecycle.listen(values.add);
    addTearDown(subscription.cancel);
    tester.binding.handleAppLifecycleStateChanged(f.AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(f.AppLifecycleState.resumed);
    await tester.pump();
    expect(
      values,
      containsAllInOrder([AppLifecycle.inactive, AppLifecycle.active]),
    );
  });
  testWidgets(
    'attachments handle missing camera, cancellation, denial and large files',
    (tester) async {
      final services = memoryServices();
      var status = ServiceStatus.cancelled;
      services.register(Operation.photo, (_) => Result.problem(status));
      final driver = FlutterDriver(tester);
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const Showcase()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Take photo'), findsNothing);
      for (final failure in [
        ServiceStatus.cancelled,
        ServiceStatus.permissionDenied,
        ServiceStatus.unavailable,
      ]) {
        status = failure;
        await driver.press('Choose image');
        await driver.expectText(imageFailure(failure));
      }
      services.register(
        Operation.photo,
        (_) => Result.success(
          SharedFile(
            'large.png',
            17 * 1024 * 1024,
            () => Stream.value(Uint8List(0)),
          ),
        ),
      );
      await driver.press('Choose image');
      await driver.expectText('Choose an image up to 16 MB');
      expect(find.text('Save image'), findsNothing);
      services.register(
        Operation.photo,
        (_) => Result.success(SharedFile.memory('photo.png', Uint8List(1))),
      );
      await driver.press('Choose image');
      await driver.expectText('Image preview is unavailable on this device');
      expect(find.text('Save image'), findsNothing);
    },
  );
  test('the native decoder rejects empty and damaged image bytes', () async {
    final services = nativeServices();
    final valid = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    for (final invalid in [
      Uint8List(0),
      Uint8List.fromList(utf8.encode('not an image')),
      Uint8List.sublistView(valid, 0, 24),
    ]) {
      final result = await services.call(Operation.validateImage, invalid);
      expect(result.status, ServiceStatus.failure);
    }
    final result = await services.call(Operation.validateImage, valid);
    expect(result.ok, isTrue, reason: result.error.toString());
  });

  testWidgets(
    'invalid recovery and expired picker access leave no save action',
    (tester) async {
      final services = memoryServices()
        ..register(
          Operation.recoverImage,
          (_) => Result.success(SharedFile.memory('broken.png', Uint8List(0))),
        )
        ..register(
          Operation.validateImage,
          (_) => const Result<void>.problem(ServiceStatus.failure),
        )
        ..register(
          Operation.photo,
          (_) => Result.success(
            SharedFile('expired.png', 1, () => throw StateError('expired')),
          ),
        );
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const Showcase()),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      await driver.expectText(
        'Could not display this image. Choose another file.',
      );
      expect(find.text('Save image'), findsNothing);
      await driver.press('Choose image');
      await driver.expectText('Unable to read the selected image');
      expect(find.text('Save image'), findsNothing);
    },
  );

  testWidgets(
    'failed and cancelled replacements keep the original single-read image',
    (tester) async {
      var reads = 0;
      final data = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );
      final original = SharedFile('photo.png', data.length, () {
        if (++reads > 1) throw StateError('Picker access has expired');
        return Stream.value(data);
      }, mimeType: 'image/png');
      final stored = <List<int>>[];
      final services = memoryServices()
        ..register(Operation.photo, (_) => Result.success(original))
        ..register(
          Operation.validateImage,
          (bytes) => bytes.length == data.length
              ? const Result<void>.success(null)
              : const Result<void>.problem(ServiceStatus.failure),
        )
        ..register(
          Operation.camera,
          (_) => Result.success(SharedFile.memory('bad.png', Uint8List(2))),
        )
        ..register(Operation.save, (file) async {
          expect(file.mimeType, 'image/png');
          stored.add(await file.bytes());
          return const Result<void>.success(null);
        });
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const Showcase()),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      await driver.press('Choose image');
      await driver.expectText('photo.png');
      await driver.press('Take photo');
      await driver.expectText(
        'Could not display this image. Choose another file.',
      );
      expect(find.text('bad.png'), findsNothing);
      services.register(
        Operation.photo,
        (_) => const Result.problem(ServiceStatus.cancelled),
      );
      await driver.press('Choose image');
      await driver.expectText('Image selection cancelled');
      await driver.press('Save image');
      await driver.expectText('Image saved');
      expect(reads, 1);
      expect(stored.single, orderedEquals(data));
    },
  );
  testWidgets('a pending Android image is recovered once on startup', (
    tester,
  ) async {
    var attempts = 0;
    final services = memoryServices()
      ..register(
        Operation.validateImage,
        (_) => const Result<void>.success(null),
      )
      ..register(Operation.recoverImage, (_) {
        attempts++;
        return Result<SharedFile?>.success(
          SharedFile.memory(
            'pending.png',
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
            ),
          ),
        );
      })
      ..register(Operation.save, (file) {
        expect(file.name, 'pending.png');
        return const Result<void>.success(null);
      });
    await tester.pumpWidget(
      ArcaneApp(services: services, child: const Showcase()),
    );
    await tester.pumpAndSettle();
    final driver = FlutterDriver(tester);
    await driver.expectText('pending.png');
    await driver.press('Save image');
    await driver.expectText('Image saved');
    expect(attempts, 1);
  });

  testWidgets(
    'restores navigation and session state after process recreation',
    (tester) async {
      final driver = FlutterDriver(tester);
      await tester.pumpWidget(
        ArcaneApp(
          restorationScopeId: 'test',
          services: memoryServices(),
          decodeLink: host.decodeLink,
          child: const Showcase(),
        ),
      );
      await tester.pumpAndSettle();
      await driver.press('Add session');
      await driver.press('Gallery');
      await driver.expectText('Controls');
      await tester.restartAndRestore();
      await tester.pumpAndSettle();
      await driver.expectText('Controls');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await driver.expectText('1 completed');
      await tester.restartAndRestore();
      await tester.pumpAndSettle();
      await driver.expectText('1 completed');
      final link = Uri.parse('${host.linkScheme}://app/gallery?tab=2#records');
      expect(host.decodeLink(link).toString(), '/gallery?tab=2#records');
      expect(
        host.decodeLink(Uri.parse('https://other.example/gallery')),
        isNull,
      );
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        system.SystemChannels.navigation.name,
        system.SystemChannels.navigation.codec.encodeMethodCall(
          system.MethodCall('pushRouteInformation', {
            'location': link.toString(),
          }),
        ),
        null,
      );
      await tester.pumpAndSettle();
      await driver.expectText('Controls');
    },
  );
  testWidgets(
    'typography renders named styles, inline spans and semantic headers',
    (tester) async {
      await tester.pumpWidget(
        ArcaneApp(
          services: memoryServices(),
          child: const Column(
            children: [
              Text.heading2('Overview'),
              Text(
                'body',
                transform: TextTransform.uppercase,
                style: TextStyle(color: Color(0xff334455)),
              ),
              RichText(
                children: [
                  TextSpan('One'),
                  TextSpan('Two', weight: FontWeight.bold),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final heading = tester.widget<f.Text>(find.text('Overview'));
      expect(heading.style!.fontWeight, f.FontWeight.w600);
      expect(heading.style!.fontSize, 24);
      expect(
        tester.widget<f.Text>(find.text('BODY')).style!.color,
        const f.Color(0xff334455),
      );
      expect(find.text('OneTwo', findRichText: true), findsOneWidget);
      expect(
        tester
            .getSemantics(find.text('Overview'))
            .getSemanticsData()
            .flagsCollection
            .isHeader,
        isTrue,
      );
    },
  );
  testWidgets('shared dashboard', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(1280, 960);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    await dashboardScenario(FlutterDriver(tester));
  });
  testWidgets('opens and closes a sheet and switches record views', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(1280, 1100);
    addTearDown(tester.view.reset);
    final driver = FlutterDriver(tester);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    await driver.press('Gallery');
    await driver.press('Open menu');
    await driver.press('Show sheet');
    await driver.expectText('Project details');
    await driver.press('Close');
    expect(find.text('Project details'), findsNothing);
    await driver.press('Calendar');
    await driver.expectText('2026 / 12');
    await driver.press('Chart');
    await driver.expectText('Mon  4');
    await driver.press('Table');
    await driver.press('2');
    await driver.expectText('Session 4');
  });
  testWidgets('gallery breadcrumb preserves the project and back history', (
    tester,
  ) async {
    final driver = FlutterDriver(tester);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    await driver.press('Add session');
    await driver.press('Gallery');
    await driver.press('Project dashboard');
    await driver.expectText('1 completed');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await driver.expectText('Gallery components');
    await driver.press('Open menu');
    await tester.tap(
      find.widgetWithText(f.MenuItemButton, 'Project dashboard'),
    );
    await tester.pumpAndSettle();
    await driver.expectText('1 completed');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await driver.expectText('Gallery components');
    expect(find.text('Show drawer'), findsNothing);
    await driver.expectText('Controls');
  });
  testWidgets('review cycle shows the three stages without motion by default', (
    tester,
  ) async {
    final driver = FlutterDriver(tester);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    await driver.press('Gallery');
    await driver.press('Review cycle');
    await tester.ensureVisible(find.text('Meet'));
    await tester.pumpAndSettle();
    for (final text in ['Plan', 'Meet', 'Log', 'STEPS']) {
      await driver.expectText(text);
    }
    await driver.press('Review cycle');
    expect(find.text('Meet'), findsNothing);
  });

  testWidgets(
    'review roles expose both card layouts and keep descriptions visible',
    (tester) async {
      final driver = FlutterDriver(tester);
      await tester.pumpWidget(
        ArcaneApp(services: memoryServices(), child: const Showcase()),
      );
      await tester.pumpAndSettle();
      await driver.press('Gallery');
      await driver.press('Review roles');
      await driver.press('Facilitator');
      await driver.expectText('Set the agenda and keep time.');
      await driver.expectText('Capture decisions and follow-up dates.');
      await driver.press('Assign owners');
      await driver.expectText('Confirm who will take each action.');
      await driver.press('Review roles');
      expect(find.text('Facilitator'), findsNothing);
    },
  );

  testWidgets('template help toggles and restores its trigger after Escape', (
    tester,
  ) async {
    final driver = FlutterDriver(tester);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    await driver.press('Gallery');
    await driver.press('Review templates');
    await driver.expectText('Check the order of the review templates.');
    await driver.expectText('Confirm who will follow up on each decision.');
    await driver.press('Template help');
    final explanation = find.text(
      'Start with the agenda. Use the next slide to check the handover.',
    );
    expect(explanation, findsOneWidget);
    await tester.sendKeyEvent(system.LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(explanation, findsNothing);
    await tester.sendKeyEvent(system.LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(explanation, findsOneWidget);
    await driver.press('Template help');
    expect(explanation, findsNothing);
  });

  testWidgets('sidebar preserves its submenu and opens the selected task', (
    tester,
  ) async {
    final driver = FlutterDriver(tester);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    await driver.press('Gallery');
    await driver.press('Open menu');
    await driver.press('Show drawer');
    final panel = find.bySemanticsIdentifier('work-queue');
    expect(tester.getSize(panel).width, 400);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).width, 600);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).width, 400);
    await driver.press('Queue items');
    await driver.press('Collapse sidebar');
    expect(find.byTooltip('Project dashboard'), findsOneWidget);
    expect(find.text('Choose a task to edit it.'), findsNothing);
    await tester.tap(find.byTooltip('Expand sidebar'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a task to edit it.'), findsOneWidget);
    expect(find.text('Research'), findsNothing);
    await driver.press('Queue items');
    await driver.press('Research');
    await driver.expectText('Edit task');
    await driver.expectText('Research');
    await driver.press('Close');
    await driver.expectText('Add task');
  });
  testWidgets('back closes the panel before changing the shared page', (
    tester,
  ) async {
    final driver = FlutterDriver(tester);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    await driver.press('Gallery');
    await driver.press('Open menu');
    await driver.press('Show drawer');
    await driver.expectText('Close');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsNothing);
    await driver.expectText('Controls');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await driver.expectText('Add task');
  });
  testWidgets(
    'session reset wins over delayed restoration and writes in order',
    (tester) async {
      final restore = Completer<Result<String?>>();
      final firstWrite = Completer<Result<void>>();
      final values = <String>[];
      final services = memoryServices()
        ..register(Operation.restoreSnapshot, (_) => restore.future)
        ..register(Operation.writeSnapshot, (entry) async {
          values.add(entry.value);
          if (values.length == 1) return firstWrite.future;
          return const Result<void>.success(null);
        });
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const Showcase()),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      await driver.press('Add session');
      await driver.press('Reset sessions');
      await driver.press('Reset count');
      restore.complete(const Result.success('7'));
      await tester.pumpAndSettle();
      await driver.expectText('0 completed');
      expect(values, ['1']);
      firstWrite.complete(const Result.success(null));
      await tester.pumpAndSettle();
      expect(values, ['1', '0']);
    },
  );

  testWidgets('queue stays intact when the first read is slow', (tester) async {
    final saved = Completer<Result<String?>>();
    final writes = <String>[];
    final services = memoryServices()
      ..register(Operation.read, (key) async {
        if (key == 'queue') return saved.future;
        return const Result<String?>.success(null);
      })
      ..register(Operation.write, (entry) {
        if (entry.key == 'queue') writes.add(entry.value);
        return const Result<void>.success(null);
      });
    await tester.pumpWidget(
      ArcaneApp(services: services, child: const Showcase()),
    );
    await tester.pumpAndSettle();
    final driver = FlutterDriver(tester);
    await driver.expectText('Loading work queue…');
    expect(find.text('Reverse order'), findsNothing);
    expect(find.text('Add task'), findsNothing);
    await driver.press('Add session');
    saved.complete(const Result.success('[["Inbox",true],["Outbox",false]]'));
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    await driver.expectText('Inbox');
    await driver.expectText('1 completed');
    await driver.press('Reverse order');
    expect(writes, ['[["Outbox",false],["Inbox",true]]']);
  });

  testWidgets(
    'queue read failures and invalid records preserve the original until recovery',
    (tester) async {
      final responses = [
        const Result<String?>.problem(ServiceStatus.permissionDenied),
        const Result<String?>.success('{'),
        const Result<String?>.success('{"not":"a list"}'),
        const Result<String?>.success('[["Task",true],["Task",false]]'),
        const Result<String?>.success('[["Old",false],[" ",true]]'),
        const Result<String?>.success('[["Pending","yes"]]'),
        const Result<String?>.success('[["Restored",true]]'),
      ];
      final writes = <String>[];
      final services = memoryServices()
        ..register(
          Operation.read,
          (key) => key == 'queue'
              ? responses.removeAt(0)
              : const Result.success(null),
        )
        ..register(Operation.write, (entry) {
          writes.add(entry.value);
          return const Result<void>.success(null);
        });
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const Showcase()),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      while (responses.isNotEmpty) {
        await driver.expectText('Could not restore the work queue');
        expect(find.text('Add task'), findsNothing);
        expect(find.text('Reverse order'), findsNothing);
        await activateWithKeyboard(tester, find.text('Retry loading queue'));
        final next = responses.isEmpty ? 'Add task' : 'Retry loading queue';
        expect(
          f.Focus.of(tester.element(find.text(next))).hasPrimaryFocus,
          isTrue,
        );
      }
      expect(writes, isEmpty);
      await driver.expectText('Restored');
      await driver.expectText('Add task');
      expect(find.text('Could not restore the work queue'), findsNothing);
    },
  );

  testWidgets('a queue write can be retried without replaying the edit', (
    tester,
  ) async {
    final writes = <String>[];
    final services = memoryServices()
      ..register(Operation.write, (entry) {
        writes.add(entry.value);
        return writes.length == 1
            ? const Result<void>.problem(ServiceStatus.failure)
            : const Result<void>.success(null);
      });
    await tester.pumpWidget(
      ArcaneApp(services: services, child: const Showcase()),
    );
    await tester.pumpAndSettle();
    final driver = FlutterDriver(tester);
    await driver.press('Reverse order');
    await driver.expectText('Queue not saved. Your edits are still here.');
    await activateWithKeyboard(tester, find.text('Retry saving queue'));
    expect(
      f.Focus.of(tester.element(find.text('Add task'))).hasPrimaryFocus,
      isTrue,
    );
    expect(writes, hasLength(2));
    expect(writes.last, writes.first);
    expect(jsonDecode(writes.last).first.first, 'Delivery');
    expect(
      find.text('Queue not saved. Your edits are still here.'),
      findsNothing,
    );
  });

  testWidgets(
    'failed project save retains the restored name and latest draft',
    (tester) async {
      final stored = Completer<Result<String?>>();
      final write = Completer<Result<void>>();
      final services = memoryServices()
        ..register(Operation.read, (key) async {
          if (key == 'project') return stored.future;
          return const Result<String?>.success(null);
        })
        ..register(Operation.write, (_) => write.future);
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const Showcase()),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      await driver.edit('Project name', 'First draft');
      await tester.ensureVisible(find.text('Save project'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save project'));
      await tester.pump();
      stored.complete(const Result.success('Prior name'));
      await tester.pump();
      await tester.enterText(find.byType(f.TextField).first, 'Latest draft');
      await tester.pump();
      write.complete(const Result.problem(ServiceStatus.failure));
      await tester.pumpAndSettle();
      await driver.expectText('Project not saved. Your draft is still here.');
      await driver.expectText('Prior name');
      await driver.expectText('Latest draft');
    },
  );

  testWidgets('a read-only host keeps queue changes local and labels them', (
    tester,
  ) async {
    final services = PlatformServices()
      ..register(
        Operation.read,
        (key) => Result<String?>.success(
          key == 'queue' ? '[["A",true],["B",false]]' : null,
        ),
      );
    await tester.pumpWidget(
      ArcaneApp(services: services, child: const Showcase()),
    );
    await tester.pumpAndSettle();
    final driver = FlutterDriver(tester);
    await driver.expectText('Queue edits are temporary on this device.');
    await driver.press('Reverse order');
    expect(
      tester.getTopLeft(find.text('B')).dy,
      lessThan(tester.getTopLeft(find.text('A')).dy),
    );
    expect(find.text('Retry saving queue'), findsNothing);
  });

  testWidgets('task validation, edit and persistent reorder', (tester) async {
    final services = memoryServices();
    final driver = FlutterDriver(tester);
    Future<void> launch() async {
      await tester.pumpWidget(
        ArcaneApp(services: services, child: const Showcase()),
      );
      await tester.pumpAndSettle();
    }

    await launch();
    await driver.press('Add task');
    await driver.press('Save task');
    await driver.expectText('Name the task');
    await driver.edit('Task name', 'Design');
    await driver.press('Save task');
    await driver.expectText('That name is already in use');
    await driver.edit('Task name', 'Review');
    await driver.press('Save task');
    await driver.press('Reverse order');
    final edit = find.descendant(
      of: find.bySemanticsLabel('Edit Review'),
      matching: find.text('Edit'),
    );
    await activateWithKeyboard(tester, edit);
    await driver.edit('Task name', 'Reviewed');
    await driver.press('Save task');
    final renamed = find.descendant(
      of: find.bySemanticsLabel('Edit Reviewed'),
      matching: find.text('Edit'),
    );
    expect(f.Focus.of(tester.element(renamed)).hasPrimaryFocus, isTrue);
    await tester.pumpWidget(const f.SizedBox.shrink());
    await launch();
    await driver.expectText('Reviewed');
    expect(find.bySemanticsLabel('Edit Reviewed'), findsOneWidget);
    expect(find.bySemanticsLabel('Edit Review'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Reviewed')).dy,
      lessThan(tester.getTopLeft(find.text('Design')).dy),
    );
  });
  testWidgets('animated canvas detaches cleanly', (tester) async {
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ascii'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Ascii playground'), findsOneWidget);
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('all widths, rotation and enlarged text', (tester) async {
    await checkThemeLayouts(tester, viewportWidths, 1.6);
  });
  testWidgets(
    'system appearance changes keep state and respect manual overrides',
    (tester) async {
      final dispatcher = tester.platformDispatcher;
      addTearDown(dispatcher.clearPlatformBrightnessTestValue);
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      dispatcher.platformBrightnessTestValue = f.Brightness.dark;
      await tester.pumpWidget(
        ArcaneApp(services: memoryServices(), child: const Showcase()),
      );
      await tester.pumpAndSettle();
      final driver = FlutterDriver(tester);
      expect(find.text('Light mode'), findsOneWidget);
      await driver.press('Add session');
      await driver.press('Light mode');
      expect(find.text('Dark mode'), findsOneWidget);
      dispatcher.platformBrightnessTestValue = f.Brightness.light;
      await tester.pumpAndSettle();
      dispatcher.platformBrightnessTestValue = f.Brightness.dark;
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(highContrast: true);
      await tester.pumpAndSettle();
      expect(find.text('Normal contrast'), findsOneWidget);
      expect(find.text('Dark mode'), findsOneWidget);
      await driver.press('Use system appearance');
      expect(find.text('Light mode'), findsOneWidget);
      expect(find.text('Use system appearance'), findsNothing);
      expect(find.text('1 completed'), findsOneWidget);
    },
  );
  testWidgets('compact showcase exposes labeled touch targets', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const f.Size(375, 812);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    final driver = FlutterDriver(tester);
    for (final route in ['Dashboard', 'Gallery', 'Ascii']) {
      if (route != 'Dashboard') await driver.press(route);
      for (final guideline in [
        labeledTapTargetGuideline,
        androidTapTargetGuideline,
      ]) {
        await expectLater(tester, meetsGuideline(guideline), reason: route);
      }
    }
  });

  testWidgets('all themes at 320 pixels with double text size', (tester) async {
    await checkThemeLayouts(tester, const [320], 2);
  });
}

Future<void> checkThemeLayouts(
  WidgetTester tester,
  List<int> widths,
  double scale,
) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final driver = FlutterDriver(tester);
  await tester.pumpWidget(
    ArcaneApp(services: memoryServices(), child: const Showcase()),
  );
  await tester.pumpAndSettle();
  await driver.press('Add session');
  for (final width in widths) {
    tester.view.physicalSize = f.Size(width.toDouble(), 800);
    await tester.pumpWidget(
      ArcaneApp(services: memoryServices(), child: const Showcase()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'width $width');
    for (final theme in ArcaneTheme.presets) {
      final dropdown = find.byType(f.DropdownButton<String>).first;
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      final item = find.text(theme.name).last;
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${theme.name} at $width');
      final active = f.Theme.of(tester.element(find.text('Dashboard')))
          .colorScheme;
      expect(active.primary, f.Color(theme.colors.accent), reason: theme.name);
      expect(active.surface, f.Color(theme.colors.surface), reason: theme.name);
      if (width == 375) {
        for (final (mode, colors) in [
          ('Dark mode', theme.darkColors),
          ('High contrast', theme.highContrastColors),
          ('Normal contrast', theme.darkColors),
          ('Light mode', theme.colors),
        ]) {
          await driver.press(mode);
          final scheme = f.Theme.of(tester.element(find.text('Dashboard')))
              .colorScheme;
          expect(
            scheme.primary,
            f.Color(colors.accent),
            reason: '${theme.name} $mode',
          );
          expect(
            scheme.surface,
            f.Color(colors.surface),
            reason: '${theme.name} $mode',
          );
        }
      }
      await driver.expectText('1 completed');
      for (final (label, expected) in [
        ('Gallery', 'Controls'),
        ('Ascii', 'Ascii playground'),
        ('Dashboard', 'Sessions'),
      ]) {
        await driver.press(label);
        await driver.expectText(expected);
        expect(
          tester.takeException(),
          isNull,
          reason: '$label ${theme.name} at $width',
        );
      }
    }
  }
}
