import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  test('anchors flip away from the edge and mirror logical alignment', () {
    ({double left, double top}) place(
      FloatingPosition position, {
      bool rtl = false,
    }) => placeFloating(
      anchor: (left: 120, top: 2, width: 80, height: 40),
      width: 100,
      height: 56,
      viewportWidth: 320,
      viewportHeight: 240,
      position: position,
      offset: 8,
      rtl: rtl,
    );
    expect(place(FloatingPosition.topStart), (left: 120.0, top: 50.0));
    expect(place(FloatingPosition.topStart, rtl: true), (
      left: 100.0,
      top: 50.0,
    ));
    expect(place(FloatingPosition.left), (left: 12.0, top: 8.0));
    expect(place(FloatingPosition.right), (left: 208.0, top: 8.0));
    for (final position in FloatingPosition.values) {
      final result = placeFloating(
        anchor: (left: 294, top: 160, width: 24, height: 50),
        width: 220,
        height: 100,
        viewportWidth: 320,
        viewportHeight: 240,
        position: position,
        offset: 8,
      );
      expect(result.left, inInclusiveRange(8, 92));
      expect(result.top, inInclusiveRange(8, 132));
    }
  });

  test('a controlled popover asks the owner and waits for a rebuild', () {
    final changes = <bool>[];
    ArcaneHoverCard card(bool open) => ArcaneHoverCard.popover(
      trigger: const Button(label: 'Open'),
      content: const Text('Contents'),
      isOpen: open,
      onOpenChange: changes.add,
    );
    final binding = StateBinding(card(false), context, (change) => change());
    addTearDown(binding.dispose);
    FloatingSurface value() => binding.build() as FloatingSurface;
    (value().trigger as Button).onPressed!();
    expect(value().open, isFalse);
    binding.update(card(true));
    expect(value().open, isTrue);
    value().dismiss();
    expect(changes, [true, false]);
    expect(value().open, isTrue);
  });

  test(
    'focus keeps a card open on pointer exit and press suppresses a tooltip',
    () {
      final binding = StateBinding(
        const ArcaneHoverCard.tooltip(child: Text('Hint'), textContent: 'Help'),
        context,
        (change) => change(),
      );
      addTearDown(binding.dispose);
      FloatingSurface value() => binding.build() as FloatingSurface;
      value().focus(true);
      value().enter(true);
      value().enter(false);
      expect(value().open, isTrue);
      value().enter(true);
      value().dismiss();
      value().enter(true);
      expect(value().open, isFalse);
      value().enter(false);
      value().enter(true);
      expect(value().open, isTrue);
    },
  );

  test('renderer requests belong to the current owner and active mode', () {
    final events = <Object>[];
    ArcaneHoverCard card(FloatingTrigger mode, {bool open = true}) =>
        ArcaneHoverCard.controlled(
          trigger: IconButton(
            icon: ArcaneIcon.house(),
            onPressed: () => events.add('button'),
          ),
          triggerType: mode,
          isOpen: open,
          textContent: 'Inbox',
          passThrough: true,
          onToggle: () => events.add('toggle'),
          onMouseEnter: () => events.add('enter'),
          onMouseLeave: () => events.add('leave'),
          onFocus: () => events.add('focus'),
          onBlur: () => events.add('blur'),
          onPress: () => events.add('press'),
          onOpenChange: events.add,
        );
    final binding = StateBinding(
      card(FloatingTrigger.hover),
      context,
      (change) => change(),
    );
    FloatingSurface surface() => binding.build() as FloatingSurface;
    final first = surface();
    expect(first.card.isTextTooltip, isTrue);
    expect(first.passThrough, isTrue);
    first.enter(true);
    first.focus(true);
    first.press!();
    first.enter(false);
    first.focus(false);
    first.dismiss();
    expect(events, ['enter', 'focus', 'press', 'leave', 'blur', false]);
    expect(surface().open, isTrue);
    binding.update(card(FloatingTrigger.click, open: false));
    first.press!();
    first.dismiss();
    final click = surface();
    click.enter(true);
    click.focus(true);
    click.press!();
    final toggle = (click.trigger as Button).onPressed!;
    toggle();
    expect(surface().open, isFalse);
    binding.update(card(FloatingTrigger.manual));
    toggle();
    surface().enter(true);
    surface().press!();
    expect(surface().trigger, isA<IconButton>());
    surface().dismiss();
    final last = surface();
    binding.dispose();
    last.dismiss();
    toggle();
    expect(events, [
      'enter',
      'focus',
      'press',
      'leave',
      'blur',
      false,
      'button',
      'toggle',
      false,
    ]);
  });

  test('keyboard hover lets clicks through until the pointer enters', () {
    final binding = StateBinding(
      const ArcaneHoverCard(trigger: Text('Anchor'), content: Text('Panel')),
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    FloatingSurface surface() => binding.build() as FloatingSurface;
    surface().focus(true);
    expect(surface().passThrough, isTrue);
    surface().enter(true);
    expect(surface().passThrough, isFalse);
    surface().enter(false);
    expect(surface().passThrough, isTrue);
    expect(surface().open, isTrue);
    surface().focus(false);
    expect(surface().open, isFalse);
  });

  test(
    'replacing a delayed hover with an owned surface cancels the timer',
    () async {
      final events = <bool>[];
      final binding = StateBinding(
        ArcaneHoverCard(
          trigger: const Text('Anchor'),
          openDelay: 5,
          onOpenChange: events.add,
        ),
        context,
        (change) => change(),
      );
      addTearDown(binding.dispose);
      (binding.build() as FloatingSurface).enter(true);
      binding.update(
        ArcaneHoverCard.controlled(
          trigger: const Text('Next'),
          isOpen: false,
          onOpenChange: events.add,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(events, isEmpty);
    },
  );
}
