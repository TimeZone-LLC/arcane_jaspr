import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

StateBinding mount(StatefulWidget widget) {
  final binding = StateBinding(
    widget,
    BuildContext(
      (_) => null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    ),
    (update) => update(),
  );
  addTearDown(binding.dispose);
  return binding;
}

extension on StateBinding {
  ArcaneDialog get panel => build() as ArcaneDialog;
  Widget get editor => (panel.child as Collection).children.last;
  Button get accept => panel.actions![1] as Button;
  TextInput get field => (editor as Collection).children.last as TextInput;
}

void main() {
  test(
    'drawer lengths are bounded and unsupported units fall back to the preset',
    () {
      for (final value in [
        '-2px',
        '0',
        '200em',
        'calc(100% - 5ch)',
        'NaN',
        'Infinity',
      ]) {
        expect(PanelExtent.parse(value), isNull);
      }
      for (final invalid in ['0vw', '-1vh', '10vmin px', '10vmaxx', '1 dvh']) {
        expect(PanelExtent.parse(invalid), isNull);
      }
      expect(PanelExtent.parse('150%')!.resolve(375), 375);
      expect(PanelExtent.parse('25%')!.resolve(800), 200);
      expect(PanelExtent.parse(' 360.5px ')!.resolve(400), 360.5);
      const drawer = ArcaneDrawer.left(
        isOpen: true,
        width: 'auto',
        child: Text('Tools'),
      );
      expect(drawer.panelWidth.resolve(999), 400);
      expect(drawer.panelHeight.resolve(500), 500);
    },
  );

  test('drawer expressions resolve before the final available-space limit', () {
    const viewport = (width: 800.0, height: 600.0);
    double length(String input, {double available = 540, double rem = 16}) =>
        PanelExtent.parse(input)!
            .resolve(available, viewport: viewport, rem: rem);
    expect(length('calc(100% - 5px)'), 535);
    expect(length('calc(100vh - 100px)'), 500);
    expect(length('calc(150% - 300px)'), 510);
    expect(length('clamp(240px, 50vw + .5rem, 480px)'), 408);
    expect(length('min(360px, calc(100% - 2rem))', available: 320), 288);
    expect(length(' MIN(360PX, 100% - 2REM) ', available: 320, rem: 32), 256);
    expect(length('max(20vmin, 12rem, 10vmax)'), 192);
    expect(length('calc(100% - (30% + 2rem) + 4px)'), 350);
    expect(length('calc(100% - min(50vw, 24rem))'), 156);
    expect(length('calc(12px - 18px)'), 0);
    expect(length('clamp(400px, 300px, 200px)'), 400);
    expect(length('min(150%, 600px)'), 540);
    expect(length('1.25rem', rem: 24), 30);
    expect(length('clamp(0px, 35%, 500px)'), 189);
    expect(
      () => PanelExtent.parse('max(1vw, 1rem)')!.resolve(540),
      throwsArgumentError,
    );
  });

  test('unsupported drawer expressions cannot leak into host output', () {
    for (final text in [
      'calc()',
      'min()',
      'min(10px,)',
      'calc(5 + 10px)',
      '10px + 20px',
      'max(10px, var(--x))',
      'min(10%, 20vh',
      'clamp(1px, 2px)',
      'clamp(1px, 2px, 3px, 4px)',
      'calc(100%-12px)',
      'calc(1rem + )',
      'calc(10px * 5px)',
      'calc(10% - nope)',
      '20px; color:red',
      'calc(100% - 1rem) extra',
      '10.rem',
      'calc(10px, 11px)',
      'calc(100% - 2em)',
      '100% - 2rem',
      '0rem',
      'max(10vw,,3rem)',
      '${'min(' * 500}20px${')' * 500}',
    ]) {
      expect(PanelExtent.parse(text), isNull, reason: text);
    }
  });

  test('viewport lengths use window dimensions before safe area clamping', () {
    const window = (width: 800.0, height: 600.0);
    double extent(String value) =>
        PanelExtent.parse(value)!.resolve(540, viewport: window);
    expect(extent('50%'), 270);
    expect(extent('50VW'), 400);
    expect(extent('50vh'), 300);
    expect(extent('50vmin'), 300);
    expect(extent('50vmax'), 400);
    expect(extent('100vh'), 540);
    expect(extent(' 12.5vw '), 100);
    expect(() => PanelExtent.parse('1vh')!.resolve(540), throwsArgumentError);
  });

  test(
    'the sheet size presets and close defaults match the original constructors',
    () {
      const content = Text('Details');
      for (final size in SheetSize.values) {
        final side = ArcaneSheet.end(isOpen: true, size: size, child: content);
        final top = ArcaneSheet.top(isOpen: true, size: size, child: content);
        expect(
          side.panelWidth!.resolve(900),
          [500, 320, 440, 600, 800, 900][size.index],
        );
        expect(
          top.panelHeight?.resolve(1000),
          [null, 300, 500, 700, 900, 1000][size.index],
        );
        expect(side.showCloseButton && top.showCloseButton, isTrue);
      }
      const bottom = ArcaneSheet.bottom(isOpen: true, child: content);
      expect(bottom.showCloseButton, isFalse);
      expect(bottom.showDragHandle, isTrue);
    },
  );

  test('a dialog only commits once and ignores a previous opening', () {
    final saved = <String>[];
    var cancelled = 0;
    DialogText dialog(bool open) => DialogText(
      title: 'Notes',
      isOpen: open,
      initialValue: 'Start',
      maxLength: 5,
      onConfirm: saved.add,
      onCancel: () => cancelled++,
    );
    final a = mount(dialog(true));
    final stale = a.field;
    stale.onChanged!('Hello!');
    expect(a.accept.enabled, isFalse);
    stale.onSubmitted!('Hello!');
    expect(saved, isEmpty);
    a.panel.onClose!();
    expect(cancelled, 1);
    expect(a.panel.isOpen, isFalse);
    a.update(dialog(false));
    a.update(dialog(true));
    stale.onSubmitted!('Bad');
    expect(a.field.value, 'Start');
    final enter = a.field.onSubmitted!;
    enter('🌳Tree');
    enter('More');
    expect(saved, ['🌳Tree']);
    expect(a.panel.isOpen, isFalse);
  });
  test('confirmation requires the exact current nonempty phrase', () {
    final confirmed = <String>[];
    ConfirmText confirm(String phrase) => ConfirmText(
      title: 'Reset',
      confirmPhrase: phrase,
      onConfirm: confirmed.add,
    );
    final a = mount(confirm(''));
    expect(a.accept.enabled, isFalse);
    a.update(confirm('Reset'));
    final edit = (a.editor as TextInput).onChanged!;
    edit('reset');
    expect(a.accept.enabled, isFalse);
    edit('Reset');
    final stale = a.accept.onPressed!;
    a.update(confirm('Clear'));
    stale();
    expect(confirmed, isEmpty);
    expect(a.accept.enabled, isFalse);
    (a.editor as TextInput).onChanged!('Clear');
    a.accept.onPressed!();
    expect(confirmed, ['Clear']);
  });
  test('date and multi-date drafts do not mutate caller state', () {
    final start = DateTime(2026, 12, 7);
    final end = DateTime(2026, 12, 9);
    final values = [start];
    List<DateTime>? result;
    final a = mount(
      DialogDateMulti(
        title: 'Dates',
        values: values,
        onConfirm: (v) => result = v,
      ),
    );
    void add(DateTime day) =>
        ((a.editor as Collection).children.first as ArcaneCalendar).onSelect!(
          day,
        );
    add(DateTime(2026, 12, 7, 9));
    add(end);
    expect(values, [start]);
    expect(result, isNull);
    ((a.editor as Collection).children[1] as Button).onPressed!();
    a.accept.onPressed!();
    expect(result, [end]);
    expect(() => result!.clear(), throwsUnsupportedError);
    final saved = <DateTime?>[];
    final b = mount(
      DialogDate(title: 'Date', value: start, onConfirm: saved.add),
    );
    ((b.editor as Collection).children.last as Button).onPressed!();
    b.accept.onPressed!();
    expect(saved, [null]);
  });
  test('a partial range cannot submit the old selection', () {
    final saved = <DateRange?>[];
    final a = mount(
      DialogDateRange(
        title: 'Window',
        value: DateRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 2),
        ),
        onConfirm: saved.add,
      ),
    );
    final calendar = mount(a.editor as ArcaneCalendar);
    void choose(String day) {
      final scroll =
          (calendar.build() as Collection).children.last
              as SingleChildScrollView;
      final grid = (scroll.child as SizedBox).child as Collection;
      grid.children
          .cast<Row>()
          .expand((row) => row.children)
          .whereType<SizedBox>()
          .map((cell) => cell.child)
          .whereType<Button>()
          .singleWhere((button) => button.label == day)
          .onPressed!();
      calendar.update(a.editor as ArcaneCalendar);
    }

    choose('14');
    expect(a.accept.enabled, isFalse);
    choose('9');
    a.accept.onPressed!();
    expect(saved.single!.start, DateTime(2026, 12, 9));
    expect(saved.single!.end, DateTime(2026, 12, 14));
  });
  test(
    'standalone time uses a single dialog and returns wall-clock values',
    () {
      final saved = <TimeOfDay?>[];
      final a = mount(
        DialogTime(
          title: 'Time',
          value: const TimeOfDay(hour: 0, minute: 45, second: 8),
          onConfirm: saved.add,
        ),
      );
      ArcaneSelect choice(int index) =>
          (((a.editor as Collection).children.first as Collection)
                  .children[index]
              as ArcaneSelect);
      choice(3).select('PM');
      choice(1).select('15');
      choice(2).select('0');
      expect(saved, isEmpty);
      a.accept.onPressed!();
      expect(saved, [const TimeOfDay(hour: 12, minute: 15)]);
    },
  );
  test('email and obscured fields choose the correct keyboard', () {
    final email = mount(DialogEmail(title: 'Email', onConfirm: (_) {}));
    expect(email.field.type, TextInputType.email);
    final password = mount(
      DialogText(
        title: 'Secret',
        onConfirm: (_) {},
        obscureText: true,
        maxLines: 3,
      ),
    );
    expect(password.field.type, TextInputType.password);
    expect(password.field, isNot(isA<TextArea>()));
  });
}
