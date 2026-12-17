import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

final context = BuildContext(
  (_) => null,
  services: PlatformServices(),
  confirm: (_, _) async => false,
  notify: (_) {},
);

StateBinding mount(StatefulWidget widget) {
  final binding = StateBinding(widget, context, (update) => update());
  addTearDown(binding.dispose);
  return binding;
}

Future<void> flush() => Future<void>.delayed(Duration.zero);

ArcaneField<String> field(ArcaneFieldProvider<String> provider, String key) =>
    ArcaneField<String>(
      provider: provider,
      meta: ArcaneFieldMetadata(key: key),
      builder: (_, value, change) => TextInput(value: value, onChanged: change),
    );

TextInput input(StateBinding binding) =>
    (binding.build() as Column).children.first as TextInput;

void main() {
  test('dotted keys preserve siblings and reject scalar parents', () async {
    const meta = ArcaneFieldMetadata(name: 'Review/First Name');
    expect(meta.effectiveKey, 'review.first_name');
    final data = <String, dynamic>{
      'review': <String, dynamic>{'id': 3},
    };
    final p = ArcaneFieldMapProvider<String>(
      storage: data,
      defaultValue: 'none',
    );
    addTearDown(p.dispose);
    expect(await p.getValue(meta.effectiveKey), 'none');
    await p.setValue(meta.effectiveKey, 'Mira');
    expect(data, {
      'review': {'id': 3, 'first_name': 'Mira'},
    });
    expect(await p.getValue(meta.effectiveKey), 'Mira');
    await expectLater(p.setValue('review.id.name', 'bad'), throwsStateError);
    expect(p.currentValue, 'Mira');
  });

  test(
    'a failed save releases the next edit without delaying other keys',
    () async {
      final log = <String>[];
      final gate = Completer<void>();
      final p = ArcaneFieldDirectProvider<String>(
        defaultValue: 'empty',
        getter: (_) async => throw StateError('offline'),
        setter: (key, value) async {
          log.add(key + value);
          if (value == '1') await gate.future;
        },
      );
      addTearDown(p.dispose);
      expect(await p.getValue('a'), 'empty');
      final changes = <String>[];
      p.watch('a').listen(changes.add);
      final first = expectLater(p.setValue('a', '1'), throwsStateError);
      final last = p.setValue('a', '2');
      await p.setValue('b', '3');
      expect(log, ['a1', 'b3']);
      gate.completeError(StateError('busy'));
      await first;
      await last;
      expect(changes, ['2']);
      expect(log, ['a1', 'b3', 'a2']);
    },
  );

  test('a commit wins over a late read and reaches both editors', () async {
    final read = Completer<String>();
    final p = ArcaneFieldDirectProvider<String>(
      defaultValue: '',
      getter: (_) => read.future,
      setter: (_, _) async {},
    );
    addTearDown(p.dispose);
    final events = <String>[];
    p.stream.listen(events.add);
    final a = mount(field(p, 'name')), b = mount(field(p, 'name'));
    expect(a.build(), isA<ArcaneLoadingSpinner>());
    await p.setValue('name', 'new');
    read.complete('old');
    await flush();
    expect(input(a).value, 'new');
    expect(input(b).value, 'new');
    expect(events, ['new']);
    input(a).onChanged!('edited');
    await flush();
    expect(input(b).value, 'edited');
    await p.setValue('other', 'external');
    expect(input(a).value, 'edited');
  });

  test('only the most recent failed draft offers retry', () async {
    var attempts = 0;
    final p = ArcaneFieldDirectProvider<String>(
      defaultValue: '',
      getter: (_) async => 'start',
      setter: (_, _) async {
        if (++attempts < 3) throw StateError('offline');
      },
    );
    addTearDown(p.dispose);
    final a = mount(field(p, 'name'));
    await flush();
    input(a).onChanged!('one');
    input(a).onChanged!('two');
    await flush();
    expect(input(a).value, 'two');
    expect(p.currentValue, 'start');
    final retry = (a.build() as Column).children.last as Button;
    retry.onPressed!();
    await flush();
    expect(p.currentValue, 'two');
    expect((a.build() as Column).children, hasLength(1));
  });

  test(
    'old listeners, callbacks and late reads cannot edit a replacement',
    () async {
      final lateRead = Completer<String>();
      final p = ArcaneFieldDirectProvider<String>(
        defaultValue: '',
        getter: (k) => k == 'slow' ? lateRead.future : Future.value(k),
        setter: (_, _) async {},
      );
      addTearDown(p.dispose);
      final q = ArcaneFieldMapProvider<String>(
        storage: {},
        defaultValue: 'second',
      );
      addTearDown(q.dispose);
      final a = mount(field(p, 'first'));
      await flush();
      final stale = input(a).onChanged!;
      a.update(field(p, 'slow'));
      a.update(field(q, 'slow'));
      await flush();
      stale('bad');
      lateRead.complete('outdated');
      await p.setValue('slow', 'external');
      expect(input(a).value, 'second');
      expect(q.storage, isEmpty);
    },
  );

  test(
    'disposal while reading leaves the application provider usable',
    () async {
      final read = Completer<String>();
      final p = ArcaneFieldDirectProvider<String>(
        defaultValue: '',
        getter: (_) => read.future,
        setter: (_, _) async {},
      );
      final a = StateBinding(
        field(p, 'a'),
        context,
        (_) => fail('update after disposal'),
      );
      a.dispose();
      read.complete('late');
      await flush();
      await p.setValue('a', 'fresh');
      expect(p.currentValue, 'fresh');
      p.dispose();
      await expectLater(p.setValue('a', 'bad'), throwsStateError);
    },
  );

  test(
    'inline fields retain edits and bind each save to its original setter',
    () async {
      final writes = <String>[];
      var reads = 0;
      ArcaneField<String> editor(String label) => ArcaneInput.textField(
        name: 'Title',
        getter: () async => 'read ${++reads}',
        setter: (s) async => writes.add(label + s),
      );
      final a = mount(editor('a'));
      await flush();
      TextInput current() =>
          ((a.build() as Column).children.first as ArcaneFieldWrapper).field
              as TextInput;
      current().onChanged!('1');
      a.update(editor('b'));
      expect(current().value, '1');
      current().onChanged!('2');
      await flush();
      expect(writes, ['a1', 'b2']);
      expect(reads, 1);
    },
  );

  test(
    'scope snapshots isolate submitted data and respect both types of errors',
    () {
      final submissions = <Map<String, dynamic>>[];
      final a = mount(
        ArcaneFormProvider(
          validator: (values) => {
            'title': values['title'] == null ? 'Required' : null,
          },
          onSubmit: submissions.add,
          builder: (_) => const Text('form'),
        ),
      );
      ArcaneFormContext form() => (a.build() as ArcaneFormScope).formContext;
      final initial = form();
      expect(() => initial.values['title'] = 'x', throwsUnsupportedError);
      initial.submit();
      expect(form().errors['title'], 'Required');
      form().setError('date', 'Too soon');
      form().setValue('title', 'Team');
      form().submit();
      expect(form().isValid, isFalse);
      expect(submissions, isEmpty);
      form().setError('date', null);
      form().submit();
      form().setValue('title', 'Next');
      expect(submissions.single, {'title': 'Team'});
      expect(initial.values, isEmpty);
      expect(() => submissions.single.clear(), throwsUnsupportedError);
      form().setError('date', 'Too late');
      form().submit();
      form().reset!();
      expect(form().values, isEmpty);
      expect(form().errors, isEmpty);
      expect(form().isValid, isTrue);
      expect(submissions.single, {'title': 'Team'});
    },
  );

  test('typed selection differentiates equal labels', () {
    final selected = <int>[];
    final choice = ArcaneEnumField.control<int>(
      value: 5,
      options: [5, 7],
      onChanged: selected.add,
      labelBuilder: (_) => 'same',
    );
    choice.select('1');
    choice.select('9');
    expect(selected, [7]);
  });

  test('controlled time requests never mutate or round the parent draft', () {
    final events = <String>[];
    ArcaneTimePicker picker({bool clock24 = false, bool disabled = false}) =>
        ArcaneTimePicker.controlled(
          id: 'time',
          value: const TimeOfDay(hour: 7, minute: 15),
          displayText: 'My time',
          label: 'Start',
          isOpen: true,
          selectedHour: clock24 ? 23 : 12,
          selectedMinute: 17,
          isPM: true,
          use24Hour: clock24,
          disabled: disabled,
          minuteInterval: 7,
          onToggle: () => events.add('toggle'),
          onSelectHour: (h) => events.add('h$h'),
          onSelectMinute: (m) => events.add('m$m'),
          onTogglePeriod: () => events.add('period'),
          onConfirm: () => events.add('confirm'),
          onCancel: () => events.add('cancel'),
          onClear: () => events.add('clear'),
        );
    final binding = mount(picker());
    Collection view() => binding.build() as Collection;
    ArcaneDialog dialog() => view().children.last as ArcaneDialog;
    List<ArcaneSelect> fields() =>
        (dialog().child as Collection).children.cast<ArcaneSelect>();
    final original = fields();
    expect(original.first.selection, '12');
    expect(original[1].value, '17');
    expect(original[1].options.last.value, '49');
    expect(original.last.selection, 'PM');
    original.first.select('0');
    original.first.select('4');
    original[1].select('14');
    original[1].select('17');
    original.last.select('PM');
    original.last.select('AM');
    expect(fields().first.selection, '12');
    expect(fields().last.selection, 'PM');
    final stale = dialog();
    stale.onClose!();
    (stale.actions!.last as Button).onPressed!();
    (view().children[2] as Button).onPressed!();
    expect(dialog().isOpen, isTrue);
    binding.update(picker(clock24: true));
    expect(fields(), hasLength(2));
    expect(fields().first.selection, '23');
    fields().first.select('0');
    binding.update(picker(disabled: true));
    expect(dialog().isOpen, isFalse);
    expect((view().children[1] as Button).enabled, isFalse);
    original.first.select('1');
    stale.onClose!();
    (stale.actions!.last as Button).onPressed!();
    expect(events, ['h4', 'm14', 'period', 'cancel', 'confirm', 'clear', 'h0']);
  });

  test(
    'controlled calendar keeps the parent month, bounds and pending range',
    () {
      final events = <String>[];
      ArcaneCalendar grid(int month) => ArcaneCalendar.controlled(
        month: DateTime(2026, month),
        mode: CalendarMode.range,
        rangeStart: DateTime(2026, 4, 7),
        minDate: DateTime(2026, 4, 6, 12),
        maxDate: DateTime(2026, 5, 20),
        disabledDates: (d) => d.day == 9,
        onSelectDate: (d) => events.add(calendarDateLabel(d)),
        onNextMonth: () => events.add('next'),
        onGoToToday: () => events.add('today'),
      );
      final binding = mount(grid(4));
      Collection view() => binding.build() as Collection;
      List<Widget> header() => (view().children.first as Wrap).children;
      Button day(String label) {
        final scroll = view().children.last as SingleChildScrollView;
        final table = (scroll.child as SizedBox).child as Collection;
        return table.children
            .whereType<Row>()
            .expand((r) => r.children)
            .whereType<SizedBox>()
            .map((cell) => cell.child)
            .whereType<Button>()
            .firstWhere((b) => b.label == label);
      }

      expect((header().first as Button).enabled, isFalse);
      final next = header()[2] as Button;
      next.onPressed!();
      (header().last as Button).onPressed!();
      expect((header()[1] as Text).data, '2026 / 4');
      expect(day('5').enabled, isFalse);
      expect(day('7').pressed, isTrue);
      expect(day('9').enabled, isFalse);
      day('6').onPressed!();
      final old = day('10');
      binding.update(grid(5));
      next.onPressed!();
      old.onPressed!();
      expect(day('21').enabled, isFalse);
      day('20').onPressed!();
      expect(events, ['next', 'today', 'Apr 6, 2026', 'May 20, 2026']);
    },
  );

  test('controlled date panel waits for approval and ignores old actions', () {
    final events = <String>[];
    ArcaneDatePicker picker(bool open) => ArcaneDatePicker.controlled(
      isOpen: open,
      displayText: 'My range',
      mode: CalendarMode.range,
      rangeValue: DateRange(
        start: DateTime(2026, 4, 3),
        end: DateTime(2026, 4, 5),
      ),
      minDate: DateTime(2026, 4),
      maxDate: DateTime(2026, 5),
      onToggle: () => events.add('toggle'),
      onClear: () => events.add('clear'),
      onRangeSelect: (range) => events.add('range ${range.start.day}'),
    );
    final binding = mount(picker(false));
    Collection view() => binding.build() as Collection;
    ArcaneDialog dialog() => view().children.last as ArcaneDialog;
    (view().children.first as Button).onPressed!();
    expect(dialog().isOpen, isFalse);
    binding.update(picker(true));
    final grid = dialog().child as ArcaneCalendar;
    expect(grid.minDate, DateTime(2026, 4));
    expect(grid.maxDate, DateTime(2026, 5));
    final span = DateRange.ordered(
      DateTime(2026, 4, 12),
      DateTime(2026, 4, 10),
    );
    grid.onRangeSelect!(span);
    expect(dialog().isOpen, isTrue);
    dialog().onClose!();
    binding.update(picker(false));
    grid.onRangeSelect!(span);
    (view().children[1] as Button).onPressed!();
    expect(events, ['toggle', 'range 10', 'toggle', 'clear']);
  });

  test(
    'styled date clear follows the current picker and works without a dialog',
    () {
      var cleared = 0;
      final theme = Theme(
        data: ArcaneTheme(
          'Picker',
          columns: ArcaneTheme.grid,
          colors: Palette.fromSeed(const ThemeSeed(primary: 0xff006b80)),
          controls: const ControlConfig(buttonStyle: ButtonStyleId.shadcn),
        ),
        child: const Text(''),
      );
      ArcaneDatePicker picker({VoidCallback? toggle}) =>
          ArcaneDatePicker.controlled(
            value: DateTime(2026, 1, 1),
            onToggle: toggle,
            onClear: () => cleared++,
          );
      final binding = StateBinding(
        picker(toggle: () {}),
        BuildContext(
          (type) => type == Theme ? theme : null,
          services: context.services,
          confirm: context.confirm,
          notify: context.notify,
        ),
        (update) => update(),
      );
      addTearDown(binding.dispose);
      Collection view() => binding.build() as Collection;
      final clear = (view().children.first as ChoiceTrigger).face!.clear!;
      binding.update(picker());
      clear();
      expect(cleared, 0);
      (view().children[1] as Button).onPressed!();
      expect(cleared, 1);
    },
  );

  test('wall time covers midnight, noon, seconds and interval limits', () {
    const midnight = TimeOfDay(hour: 0, minute: 5);
    expect(midnight.format(), '12:05 AM');
    expect(midnight.copyWith(hour: 12).format(), '12:05 PM');
    final stamp = TimeOfDay.fromDateTime(DateTime(2026, 1, 1, 23, 7, 9));
    expect(stamp.format(use24Hour: true, showSeconds: true), '23:07:09');
    expect(const ArcaneTimePicker(minuteInterval: -2).step, 1);
    expect(const ArcaneTimePicker(minuteInterval: 90).step, 60);
  });

  test(
    'time picker stages period, interval and seconds until confirmation',
    () {
      final saved = <TimeOfDay?>[];
      ArcaneTimePicker picker(int hour) => ArcaneTimePicker(
        value: TimeOfDay(hour: hour, minute: 17),
        onChanged: saved.add,
        minuteInterval: 15,
        showSeconds: true,
      );
      final a = mount(picker(0));
      Collection view() => a.build() as Collection;
      void open() => (view().children.first as Button).onPressed!();
      ArcaneDialog dialog() => view().children.last as ArcaneDialog;
      ArcaneSelect select(int index) =>
          (dialog().child as Collection).children[index] as ArcaneSelect;
      void press(String label) => dialog().actions!
          .cast<Button>()
          .firstWhere((b) => b.label == label)
          .onPressed!();
      open();
      expect(select(1).options.map((o) => o.value), ['0', '15', '30', '45']);
      select(3).select('PM');
      press('Cancel');
      expect(saved, isEmpty);
      open();
      select(3).select('PM');
      select(2).select('9');
      press('Set time');
      expect(saved.single, const TimeOfDay(hour: 12, minute: 15, second: 9));
      open();
      press('Clear');
      expect(saved.last, isNull);
      open();
      a.update(picker(13));
      expect(dialog().isOpen, isFalse);
    },
  );
}
