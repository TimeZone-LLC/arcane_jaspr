import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );

  test(
    'a migrated bottom-right position survives queue placement and edits',
    () {
      final manager = ToastManager();
      addTearDown(manager.dispose);
      final binding = StateBinding(
        ArcaneSonner(manager: manager, position: ToastPosition.topLeft),
        context,
        (change) => change(),
      );
      addTearDown(binding.dispose);
      manager.show(
        const ToastData(position: .bottomRight, id: 'fixed', message: 'Saved'),
      );
      manager.show(const ToastData(id: 'inherited', message: 'New'));
      manager.update('fixed', (entry) => entry.copyWith(message: 'Updated'));
      final stack = binding.build() as ToastStack;
      expect(stack.edge(true).single.position, ToastPosition.topLeft);
      expect(stack.edge(false).single.position, ToastPosition.bottomRight);
      expect(stack.edge(false).single.message, 'Updated');
    },
  );

  test(
    'queues stay independent, reject duplicates and preserve update order',
    () {
      final one = ToastManager(), two = ToastManager();
      final first = one.info('Oldest');
      expect(first, two.success('Independent'));
      final next = one.warning('Second');
      one.error('Third');
      expect(one.toasts.map((e) => e.duration), [6000, 5000, 4000]);
      expect(
        () => one.show(ToastData(id: first, message: 'Collision')),
        throwsArgumentError,
      );
      expect(
        () =>
            one.update(first, (_) => ToastData(id: next, message: 'Collision')),
        throwsArgumentError,
      );
      one.update(next, (item) => item.copyWith(message: 'Changed'));
      expect(one.toasts.map((e) => e.message), ['Third', 'Changed', 'Oldest']);
      one.dismissAll();
      expect(two.toasts.single.message, 'Independent');
      one.dispose();
      expect(() => one.info('Later'), throwsStateError);
    },
  );

  test(
    'synchronous edits supersede promises and formatting errors settle',
    () async {
      final manager = ToastManager();
      addTearDown(manager.dispose);
      void replace() {
        manager.removeListener(replace);
        manager.update(
          manager.toasts.single.id,
          (d) => d.copyWith(message: 'Manual'),
        );
      }

      manager.addListener(replace);
      manager.promise(
        Future.value(1),
        loading: 'Pending',
        success: (_) => fail('stale result'),
        error: (_) => fail('stale error'),
      );
      manager.promise(
        Future.value(2),
        loading: 'Formatting',
        success: (_) => throw const FormatException(),
        error: (_) => 'Invalid',
      );
      await Future<void>.delayed(Duration.zero);
      expect(manager.toasts.map((e) => e.message), ['Invalid', 'Manual']);
      expect(manager.toasts.first.variant, ToastVariant.error);
    },
  );

  test('promise results only replace their own live loading notice', () async {
    final manager = ToastManager();
    final calls = <String>[];
    String watch(Completer<String> result) => manager.promise(
      result.future,
      loading: 'Saving',
      success: (text) {
        calls.add(text);
        return text;
      },
      error: (error) {
        calls.add('error');
        return 'Failed';
      },
    );
    final first = Completer<String>(), second = Completer<String>();
    final id = watch(first);
    expect(manager.toasts.single.dismissible, isFalse);
    watch(second);
    second.completeError(StateError('Offline'));
    await Future<void>.delayed(Duration.zero);
    first.complete('Saved');
    await Future<void>.delayed(Duration.zero);
    expect(manager.toasts.map((e) => e.message), ['Failed', 'Saved']);
    expect(manager.toasts.map((e) => e.duration), [6000, 4000]);
    expect(manager.toasts.every((e) => e.dismissible), isTrue);
    expect(manager.toasts.last.id, id);

    final removed = Completer<String>(),
        edited = Completer<String>(),
        late = Completer<String>();
    final stale = watch(removed);
    manager.dismiss(stale);
    manager.show(ToastData(id: stale, message: 'Newer'));
    manager.update(watch(edited), (entry) => entry.copyWith(message: 'Edited'));
    removed.complete('Too late');
    edited.completeError(StateError('Replaced'));
    await Future<void>.delayed(Duration.zero);
    expect(manager.toasts.first.message, 'Edited');
    expect(manager.toasts[1].message, 'Newer');
    watch(late);
    manager.dispose();
    late.complete('Finished');
    await Future<void>.delayed(Duration.zero);
    expect(manager.toasts, isEmpty);
    expect(calls, ['error', 'Saved']);
  });

  test(
    'listener removal, manager replacement and detached inputs are isolated',
    () {
      final one = ToastManager(), two = ToastManager();
      var revisions = 0;
      final binding = StateBinding(
        ArcaneSonner(
          manager: one,
          position: ToastPosition.topLeft,
          maxVisible: 1,
        ),
        context,
        (change) {
          change();
          revisions++;
        },
      );
      one.info('first');
      one.success('second');
      final stack = binding.build() as ToastStack;
      expect(stack.edge(true).single.message, 'second');
      binding.update(ArcaneToast.container(manager: two, passThrough: true));
      one.dismissAll();
      expect(revisions, 2);
      two.info('third');
      final third = (binding.build() as ToastStack).children.single;
      expect(third.message, 'third');
      expect(third.passThrough, isTrue);
      binding.dispose();
      two.info('detached');
      expect(revisions, 3);
      void removed() => fail('detached listener invoked');
      two.addListener(() => two.removeListener(removed));
      two.addListener(removed);
      two.dismissAll();
    },
  );

  test(
    'external notifications stay visible until their owner removes them',
    () async {
      final events = <String>[];
      final items = [
        ArcaneToast(
          id: 'a',
          message: 'Ready',
          duration: 1,
          onClose: () => events.add('close'),
          action: ToastAction(
            label: 'Read',
            onPressed: () => events.add('read'),
          ),
        ),
        const ArcaneToast(message: 'Waiting'),
        const ArcaneToast(message: 'Hidden'),
      ];
      ToastStack stack(ToastPosition position) => ArcaneToastRegion(
        position: position,
        offset: 15,
        edgeOffset: 5,
        maxVisible: 2,
        toasts: items,
      ).build(context) as ToastStack;
      final bottom = stack(ToastPosition.bottomLeft);
      final top = stack(ToastPosition.topRight);
      expect(bottom.edgeOffset, 5);
      expect(bottom.edge(false).map((item) => item.message), [
        'Waiting',
        'Ready',
      ]);
      expect(top.edge(true).map((item) => item.message), ['Ready', 'Waiting']);
      expect(top.children.first.key, bottom.children.last.key);
      expect(top.children.map((item) => item.key).toSet(), hasLength(2));
      final binding = StateBinding(
        top.children.first,
        context,
        (change) => change(),
      );
      addTearDown(binding.dispose);
      final surface = binding.build() as ToastSurface;
      expect(surface.stacked, isTrue);
      surface.onPresent();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final read = (surface.content.actions.first as Button).onPressed!;
      read();
      expect(events, ['read']);
      surface.content.dismiss!();
      expect(binding.build(), isA<ToastSurface>());
      binding.update(stack(ToastPosition.topRight).children.first);
      surface.content.dismiss!();
      read();
      expect(events, ['read', 'close']);
      expect(
        ArcaneToastRegion(toasts: items, maxVisible: 0).build(context),
        isA<SizedBox>(),
      );
      expect(
        () =>
            ArcaneToastRegion(toasts: [items.first, items.first])
                .build(context),
        throwsArgumentError,
      );
    },
  );

  test(
    'controlled toasts keep actions, hover and dismissal independent',
    () async {
      final log = <String>[];
      ArcaneToast toast({bool exiting = false}) => ArcaneToast.controlled(
        message: 'Saved',
        isHovered: true,
        isExiting: exiting,
        duration: 1,
        action: ToastAction(label: 'Show', onPressed: () => log.add('action')),
        onMouseEnter: () => log.add('enter'),
        onMouseLeave: () => log.add('leave'),
        onDismiss: () => log.add('close'),
      );
      final binding = StateBinding(toast(), context, (change) => change());
      addTearDown(binding.dispose);
      final surface = binding.build() as ToastSurface;
      expect(surface.isHovered, isTrue);
      surface.onPresent();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(log, isEmpty);
      surface.onHover(true);
      surface.onHover(true);
      surface.onHover(false);
      (surface.content.actions.first as Button).onPressed!();
      surface.content.dismiss!();
      expect(binding.build(), isA<ToastSurface>());
      expect(log, ['enter', 'leave', 'action', 'close']);
      binding.update(toast(exiting: true));
      final closing = binding.build() as ToastSurface;
      expect(closing.isExiting, isTrue);
      surface.onHover(true);
      surface.content.dismiss!();
      closing.onHover(true);
      closing.content.dismiss!();
      (closing.content.actions.first as Button).onPressed!();
      expect(log, ['enter', 'leave', 'action', 'close']);
      final region = ArcaneToastRegion(toasts: [toast()], passThrough: true);
      final stacked = (region.build(context) as ToastStack).children.single;
      expect(stacked.passThrough, isTrue);
      expect(stacked.isHovered, isTrue);
      stacked.onDismiss!();
      expect(log.last, 'close');
      expect(log, hasLength(5));
    },
  );

  test('a toast waits for presentation and only closes once', () async {
    var count = 0;
    final binding = StateBinding(
      ArcaneToast(message: 'Saved', duration: 1, onClose: () => count++),
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final surface = binding.build() as ToastSurface;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(count, 0);
    surface.onPresent();
    surface.onFocus(true);
    surface.onHover(true);
    surface.onFocus(false);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(count, 0);
    surface.onHover(false);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    surface.content.dismiss!();
    expect(count, 1);
    expect(binding.build(), isA<SizedBox>());
  });

  test('updates replace actions and a new id repeats an identical message', () {
    final log = <String>[];
    ArcaneToast toast(String id, String value) => ArcaneToast(
      id: id,
      message: 'Ready',
      action: ToastAction(label: 'Open', onPressed: () => log.add(value)),
      onClose: () => log.add('closed $value'),
    );
    final binding = StateBinding(
      toast('one', 'old'),
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    binding.update(toast('one', 'current'));
    final surface = binding.build() as ToastSurface;
    final button = surface.content.actions.first as Button;
    button.onPressed!();
    button.onPressed!();
    expect(log, ['current', 'closed current']);
    binding.update(toast('one', 'new'));
    expect(binding.build(), isA<SizedBox>());
    binding.update(toast('two', 'new'));
    expect(binding.build(), isA<ToastSurface>());
  });

  test('loading can persist until replaced by a result', () {
    final binding = StateBinding(
      const ArcaneToast(
        message: 'Saving',
        duration: 0,
        dismissible: false,
        variant: ToastVariant.loading,
      ),
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final pending = binding.build() as ToastSurface;
    pending.onPresent();
    expect(pending.content.actions, isEmpty);
    expect(pending.content.alert.urgent, isFalse);
    binding.update(
      const ArcaneToast(message: 'Failed', variant: ToastVariant.error),
    );
    final failure = binding.build() as ToastSurface;
    expect(failure.content.alert.urgent, isTrue);
    expect(failure.content.dismiss, isNotNull);
  });
}
