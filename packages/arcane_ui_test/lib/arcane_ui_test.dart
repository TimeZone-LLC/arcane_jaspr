import 'package:arcane_ui/arcane_ui.dart';

export 'package:arcane_ui/arcane_ui.dart';
export 'package:arcane_ui_test/src/catalogue.dart';
export 'package:arcane_ui_test/src/frame_statistics.dart';

/// Keep answers and disclosure state while the reader changes editions.
class GuideProbe extends StatefulWidget {
  final List<int> changes;
  const GuideProbe(this.changes, {super.key});
  @override
  State<GuideProbe> createState() => _GuideProbeState();
}

class _GuideProbeState extends State<GuideProbe> {
  int edition = 0;
  @override
  Widget build(BuildContext context) {
    const answers = [
      (question: 'Where is my draft?', answer: 'On this device'),
      (question: 'Where is my draft?', answer: 'In shared storage'),
    ];
    return SingleChildScrollView(
      child: ArcaneScaffold(
        title: 'Draft guide',
        body: Collection(
          children: [
            ArcaneInputGroup(
              children: [
                const ArcaneFieldTitle('Edition'),
                ArcaneToggleButtonGroup(
                  options: const ['Local', 'Team'],
                  selectedIndex: edition,
                  onChanged: (value) {
                    widget.changes.add(value);
                    setState(() => edition = value);
                  },
                ),
              ],
            ),
            const Gutter.small(),
            const ArcaneDisclosureGroup(
              initialOpenIndex: 0,
              items: [
                ArcaneDisclosureItem(
                  summary: Text('Saving'),
                  content: Text('Autosave enabled'),
                ),
                ArcaneDisclosureItem(
                  summary: Text('Recovery'),
                  content: Text('Reopen the editor'),
                ),
              ],
            ),
            ArcaneFaqAccordion(
              faqs: edition == 0 ? answers : answers.reversed.toList(),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> exerciseGuide(Driver driver) async {
  await driver.expectText('Autosave enabled');
  await driver.press('Recovery');
  await driver.press('Where is my draft?');
  await driver.expectText('On this device');
  await driver.press('Team');
  await driver.press('Team');
  await driver.expectText('Reopen the editor');
  await driver.expectText('Autosave enabled');
  await driver.expectText('On this device');
}

/// Rebuild the open panel with a different record and route callback.
Widget recordLinksProbe(int record, List<String> log) {
  void navigate(Uri uri) => log.add('$record $uri');
  return SingleChildScrollView(
    child: Collection(
      children: [
        ArcaneNavDropdown(
          label: 'Record links',
          width: 260,
          onNavigate: navigate,
          content: Collection(
            children: [
              const ArcaneDropdownSectionHeader(title: 'Review actions'),
              const ArcaneDropdownDivider(),
              ArcaneDropdownItem(
                label: 'Review entry',
                href: '#/review/$record',
                icon: ArcaneIcon.fileText(),
              ),
            ],
          ),
        ),
        ArcaneSidebar(
          label: 'Records',
          onNavigate: navigate,
          children: [
            const ArcaneSidebarExpanded(children: [Text('All records')]),
            const ArcaneSidebarCollapsed(children: [Text('List')]),
            ArcaneSidebarGroup(
              label: 'Library',
              children: [
                ArcaneSidebarSection(
                  label: 'Entries',
                  children: [
                    ArcaneSidebarItem(
                      label: 'Record',
                      selected: true,
                      href: '#/record/$record',
                    ),
                    const ArcaneSidebarSeparator(),
                    const ArcaneSidebarItem(
                      label: 'Read separately',
                      href: '/document',
                      isExternal: true,
                    ),
                    const ArcaneSidebarItem(
                      label: 'Disabled',
                      disabled: true,
                      href: '/hidden',
                    ),
                    ArcaneSidebarItem(
                      label: 'Override',
                      href: '/ignored',
                      onTap: () => log.add('override'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        Search(
          label: 'Filter',
          showDropdown: true,
          onNavigate: navigate,
          results: [
            SearchResult(title: 'Match', href: '#/match/$record'),
            const SearchResult(
              title: 'Reference',
              href: 'https://example.org/docs',
            ),
            const SearchResult(title: 'Invalid', href: 'https:missing-host'),
            SearchResult(
              title: 'Edit match',
              href: '/ignored',
              onTap: () => log.add('edit'),
            ),
          ],
        ),
        ArcaneGallery(
          ariaLabel: 'Preview',
          onNavigate: navigate,
          tiles: [
            ArcaneGalleryTile(
              title: 'Open preview',
              href: '#/preview/$record',
              media: const ArcaneGalleryMedia(
                aspectRatio: 4,
                alt: 'Review cover',
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Context menus retain primary form actions. Ordinary dropdowns replace them.
Widget menuFormProbe(List<String> events) {
  final items = [
    MenuItemAction(label: 'Inspect', onSelect: () => events.add('inspect')),
  ];
  return FormActions(
    submit: () => events.add('submit'),
    reset: () => events.add('reset'),
    child: ButtonGroup(
      children: [
        ArcaneContextMenu(
          trigger: const Button(label: 'Save record', type: ButtonType.submit),
          items: items,
        ),
        ArcaneContextMenu(
          trigger: Button(
            label: 'Reset record',
            type: ButtonType.reset,
            preserveDefaultAction: true,
            onPressed: () => events.add('press'),
          ),
          items: items,
        ),
        ArcaneDropdownMenu(
          trigger: const Button(
            id: 'other-actions',
            label: 'Options',
            type: ButtonType.submit,
          ),
          items: items,
        ),
      ],
    ),
  );
}

/// A destructive child must not run while its parent opens a menu.
Widget menuTriggerProbe(List<String> events) {
  void unexpected() => events.add('child action');
  final items = [
    MenuItemAction(
      label: 'Archive draft',
      onSelect: () => events.add('archive'),
    ),
  ];
  return ButtonGroup(
    children: [
      PopupMenu(
        child: DeleteIconButton(onPressed: unexpected),
        items: items,
      ),
      ArcaneDropdownMenu(
        trigger: IconButton(
          icon: ArcaneIcon.plus(),
          tooltip: 'Add options',
          onPressed: unexpected,
        ),
        items: items,
      ),
      TextButtonMenu(
        child: Fab(
          icon: ArcaneIcon.plus(),
          label: 'Create',
          href: '#unexpected',
          onNavigate: (_) => unexpected(),
        ),
        items: items,
      ),
      OutlineButtonMenu(label: 'Review', items: items),
      DeleteMenuButton(
        label: 'Delete draft',
        onPressed: () => events.add('delete'),
      ),
      ArcaneDropdownMenu(
        trigger: IconButton(
          icon: ArcaneIcon.plus(),
          tooltip: 'Locked',
          disabled: true,
        ),
        items: items,
      ),
    ],
  );
}

/// Drive identical behavior on a live host, with the host choosing how to pump.
abstract interface class Driver {
  Future<void> press(String label);
  Future<void> edit(String label, String value);
  Future<void> expectText(String value);
}

Future<void> dashboardScenario(Driver driver) async {
  await driver.press('Add session');
  await driver.expectText('1 completed');
  await driver.press('Save project');
  await driver.expectText('Enter a project name');
  await driver.edit('Project name', 'Aurora');
  await driver.press('Save project');
  await driver.expectText('Project saved');
  await driver.press('Dark mode');
  await driver.expectText('1 completed');
  await driver.press('Gallery');
  await driver.expectText('Controls');
  await driver.press('Check title');
  await driver.expectText('Enter a review name');
  await driver.expectText('Needs changes');
  await driver.press('Use project name');
  await driver.expectText('Title accepted');
  await driver.press('Dismiss');
  await driver.expectText('Title accepted');
  await driver.press('How do priorities work?');
  await driver.expectText('Urgent items are reviewed first.');
  await driver.press('Can I change a priority?');
  await driver.expectText('Choose another priority before review.');
  await driver.press('Review options');
  await driver.expectText('No priority selected');
  await driver.press('Cancel');
  await driver.press('Choose a reviewer');
  await driver.edit('Find reviewer', 'mobile');
  await driver.press('Alex Ross');
  await driver.press('User research');
  await driver.expectText('Digest · Alex · 2 topics');
  await driver.press('One topic only');
  await driver.expectText('Digest · Alex · 1 topic');
  await driver.press('Shipping');
  await driver.press('Shipping');
  await driver.expectText('Digest · Alex · 0 topics');
  await driver.press('One topic only');
  await driver.expectText('Digest · Alex · 2 topics');
  await driver.press('Every week');
  await driver.expectText('Every two weeks');
  await driver.press('Pin schedule');
  await driver.expectText('Digest · Alex · 2 topics · Pinned');
  await driver.press('Open menu');
  await driver.press('Review cadence');
  await driver.press('Every 4 weeks');
  await driver.expectText('Every four weeks');
  await driver.press('Open menu');
  await driver.press('Keep schedule pinned');
  await driver.expectText('Digest · Alex · 2 topics');
  await driver.press('Dec 14, 2026 - Dec 18, 2026');
  await driver.press('23');
  await driver.expectText('Start Dec 23, 2026. Choose an end date.');
  await driver.press('21');
  await driver.expectText('Dec 21, 2026 - Dec 23, 2026');
  await driver.press('Selection');
  await driver.press('Select all sessions');
  await driver.expectText('15 sessions selected');
  await driver.press('Jump to');
  await driver.press('Last session');
  await driver.expectText('Session 15');
  await driver.press('Jump to');
  await driver.press('First selected session');
  await driver.expectText('Session 1');
  await driver.press('Selection');
  await driver.press('Clear selection');
  await driver.expectText('0 sessions selected');
  await driver.press('Find a command');
  await driver.edit('Search commands', 'missing command');
  await driver.expectText('No results found.');
  await driver.edit('Search commands', '  DASH   pages ');
  await driver.press('Open dashboard');
  await driver.expectText('Aurora');
}

/// Check that dismissing a notice leaves the active slide and submenu intact.
Widget announcementProbe(List<String> events, {required bool hero}) {
  const slides = [Text('First story'), Text('Second story')];
  void visit() => events.add('visit');
  void dismiss() => events.add('dismiss');
  return SliverScreen(
    header: hero
        ? ArcaneTopAnnouncementBar(
            message: 'Release available',
            ctaText: 'Read notes',
            onCtaClick: visit,
            onDismiss: dismiss,
          )
        : ArcaneInlineHeroBanner(
            message: 'Release available',
            ctaText: 'Read notes',
            onCtaClick: visit,
            onDismiss: dismiss,
          ),
    sliver: ArcaneSidebarSubMenu(
      label: 'Stories',
      children: [
        if (hero)
          const ArcaneHeroCarousel(
            height: 80,
            autoPlayInterval: 0,
            children: slides,
          )
        else
          const ArcaneNavigableCarousel(children: slides),
      ],
    ),
  );
}

/// Exercise the same date and time drafts on both hosts. The host checks
/// the returned values. An early save or duplicate callback fails the step.
Future<List<Object?>> calendarDialogScenario(
  Driver driver,
  Future<void> Function(Widget dialog) show,
) async {
  final saved = <Object?>[];
  Future<void> commit(String title) async {
    if (saved.isNotEmpty) throw StateError('$title committed before Done');
    await driver.press('Done');
    if (saved.length != 1) {
      throw StateError('$title committed ${saved.length} times');
    }
  }

  final start = DateTime(2026, 12, 8);
  await show(DialogDate(title: 'Day', value: start, onConfirm: saved.add));
  await driver.press('12');
  await commit('Day');
  final day = saved.removeLast();

  await show(
    DialogDateMulti(title: 'Days', values: [start], onConfirm: saved.add),
  );
  await driver.press('14');
  await driver.press('14');
  await driver.press('Remove Dec 8, 2026');
  await commit('Days');
  final days = saved.removeLast();

  await show(
    DialogTime(
      title: 'Time',
      value: const TimeOfDay(hour: 14, minute: 25),
      onConfirm: saved.add,
    ),
  );
  await driver.press('Clear');
  await commit('Time');
  return [day, days, saved.single];
}

PlatformServices memoryServices() {
  final store = <String, String>{};
  return PlatformServices()
    ..register(Operation.read, (key) => Result.success(store[key]))
    ..register(Operation.write, (item) {
      store[item.key] = item.value;
      return const Result<void>.success(null);
    });
}

class Probe extends StatefulWidget {
  final String id;
  final List<String> log;
  const Probe(this.id, this.log, {super.key});
  @override
  State<Probe> createState() => _ProbeState();
}

class _ProbeState extends State<Probe> {
  var count = 0;
  @override
  void initState() => widget.log.add('init ${widget.id}');
  @override
  void didUpdateWidget(Probe oldWidget) =>
      widget.log.add('update ${oldWidget.id}');
  @override
  void didChangeDependencies() => widget.log.add('dependencies ${widget.id}');
  @override
  void dispose() => widget.log.add('dispose ${widget.id}');
  @override
  Widget build(BuildContext context) => Button(
    label: '${widget.id} $count ${context.theme.name}',
    onPressed: () => setState(() => count++),
  );
}

Widget probeTree(List<String> ids, List<String> log, ArcaneTheme theme) =>
    Theme(
      data: theme,
      child: Column(
        children: [for (final id in ids) Probe(id, log, key: ValueKey(id))],
      ),
    );

/// Two items fit exactly on each axis. The third must start a new run.
/// Rebuild the same keyed probes for all eight direction combinations.
class WrapProbe extends StatefulWidget {
  final List<String> log;
  const WrapProbe(this.log, {super.key});
  @override
  State<WrapProbe> createState() => _WrapProbeState();
}

class _WrapProbeState extends State<WrapProbe> {
  int step = 0;
  @override
  Widget build(BuildContext context) => ArcaneDirection(
    value: step & 4 == 0 ? ArcaneDirectionValue.ltr : ArcaneDirectionValue.rtl,
    children: [
      Button(label: 'Next layout', onPressed: () => setState(() => step++)),
      Center(
        child: SizedBox(
          width: 301,
          height: 121,
          child: Wrap.gaps(
            direction: step.isEven ? Axis.horizontal : Axis.vertical,
            reverse: step & 2 != 0,
            rowGap: 9,
            columnGap: 13,
            children: [
              for (final id in ['A', 'B', 'C'])
                SizedBox(
                  key: ValueKey(id),
                  width: 144,
                  height: 56,
                  child: Probe(id, widget.log),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Identical fallback titles exercise the renderer's index-based identity.
class AccordionProbe extends StatefulWidget {
  final List<(int, bool)> requests;
  const AccordionProbe(this.requests, {super.key});
  @override
  State<AccordionProbe> createState() => _AccordionProbeState();
}

class _AccordionProbeState extends State<AccordionProbe> {
  final open = {0};
  @override
  Widget build(BuildContext context) => Collection(
    children: [
      ArcaneAccordion.indexed(
        items: const [
          ArcaneAccordionItem(
            title: 'Details',
            category: 'A',
            customTitle: Text('First'),
            content: 'First answer',
          ),
          ArcaneAccordionItem(
            title: 'Details',
            category: 'B',
            customTitle: Text('Second'),
            content: 'Second answer',
            accentColor: Color(0xff114477),
          ),
        ],
        openItems: open,
        variant: AccordionVariant.faq,
        allowMultiple: true,
        bordered: true,
        defaultAccentColor: const Color(0xff773311),
        onToggle: (index, value) => widget.requests.add((index, value)),
      ),
      Button(
        label: 'Apply request',
        onPressed: () => setState(() {
          if (widget.requests.isEmpty) return;
          final (index, value) = widget.requests.last;
          if (value) {
            open.add(index);
          } else {
            open.remove(index);
          }
        }),
      ),
    ],
  );
}

/// Request a new selection without committing it until the parent agrees.
class ControlledTabsProbe extends StatefulWidget {
  final List<int> requests;
  const ControlledTabsProbe(this.requests, {super.key});
  @override
  State<ControlledTabsProbe> createState() => _ControlledTabsProbeState();
}

class _ControlledTabsProbeState extends State<ControlledTabsProbe> {
  int index = 0;
  @override
  Widget build(BuildContext context) => Collection(
    children: [
      ArcaneTabs.controlled(
        tabs: const [
          ArcaneTabItem(label: 'First', content: Text('First panel')),
          ArcaneTabItem(
            label: 'Locked',
            content: Text('Locked panel'),
            disabled: true,
          ),
          ArcaneTabItem(label: 'Last', content: Text('Last panel')),
        ],
        selectedIndex: index,
        onChanged: widget.requests.add,
      ),
      Button(
        label: 'Apply',
        onPressed: () => setState(() => index = widget.requests.last),
      ),
      Button(label: 'Lock', onPressed: () => setState(() => index = 1)),
      Button(label: 'Clear', onPressed: () => setState(() => index = -1)),
    ],
  );
}

/// A fixed seed and stopped clock let both hosts verify the same first frame.
/// Give the probe a 2400 by 1200 logical viewport to reach both grid limits.
class SceneProbe extends StatefulWidget {
  final AsciiFieldController controller;
  const SceneProbe(this.controller, {super.key});

  static String expected(AsciiEffect effect) {
    final grid = AsciiGrid(160, 56);
    grid.frame(effect, 0);
    return grid.text;
  }

  @override
  State<SceneProbe> createState() => _SceneProbeState();
}

class _SceneProbeState extends State<SceneProbe> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final effect = AsciiEffect.values[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Button(
          label: 'Advance',
          onPressed: () => setState(() {
            index = (index + 1) % AsciiEffect.values.length;
          }),
        ),
        AsciiField(
          controller: widget.controller,
          effect: effect,
          speed: 0,
          height: 960,
          label: effect.name,
        ),
      ],
    );
  }
}

/// Both hosts exercise the same parent-owned date and time drafts.
class PickerProbe extends StatefulWidget {
  final List<String> events;
  const PickerProbe(this.events, {super.key});
  @override
  State<PickerProbe> createState() => _PickerProbeState();
}

class _PickerProbeState extends State<PickerProbe> {
  bool dateOpen = false, timeOpen = false, pm = false;
  int month = 4;
  DateTime? date = DateTime(2026, 4, 7);
  TimeOfDay? time = const TimeOfDay(hour: 0, minute: 15);
  @override
  Widget build(BuildContext context) => Collection(
    children: [
      ArcaneDatePicker.controlled(
        label: 'Review date',
        displayText: date == null ? 'Choose review' : 'Review day ${date!.day}',
        isOpen: dateOpen,
        value: date,
        onToggle: () => setState(() => dateOpen = !dateOpen),
        onClear: () => setState(() {
          widget.events.add('date cleared');
          date = null;
        }),
        calendar: ArcaneCalendar.controlled(
          month: DateTime(2026, month),
          selected: date,
          showToday: false,
          minDate: DateTime(2026, 4, 5),
          maxDate: DateTime(2026, 5, 20),
          onNextMonth: () => setState(() {
            month++;
            widget.events.add('next');
          }),
          onSelectDate: (day) => setState(() {
            date = day;
            dateOpen = false;
            widget.events.add(calendarDateLabel(day));
          }),
        ),
      ),
      ArcaneTimePicker.controlled(
        label: 'Review time',
        displayText: time?.format() ?? 'Choose hour',
        isOpen: timeOpen,
        value: time,
        minuteInterval: 15,
        selectedHour: 12,
        selectedMinute: 15,
        isPM: pm,
        onToggle: () => setState(() {
          timeOpen = !timeOpen;
          pm = time?.isPM ?? false;
        }),
        onTogglePeriod: () => setState(() {
          widget.events.add('period');
          pm = !pm;
        }),
        onCancel: () => setState(() {
          widget.events.add('cancel');
          timeOpen = false;
        }),
        onConfirm: () => setState(() {
          time = TimeOfDay(hour: pm ? 12 : 0, minute: 15);
          widget.events.add('confirm');
          timeOpen = false;
        }),
        onClear: () => setState(() {
          time = null;
          widget.events.add('time cleared');
        }),
      ),
    ],
  );
}

class SelectorProbe extends StatefulWidget {
  final List<int?> events;
  const SelectorProbe(this.events, {super.key});
  @override
  State<SelectorProbe> createState() => _SelectorProbeState();
}

class _SelectorProbeState extends State<SelectorProbe> {
  int? value;
  @override
  Widget build(BuildContext context) => Selector<int>(
    id: 'stage',
    label: 'Stage',
    values: const [11, 12, 13],
    labelBuilder: (n) => n == 13 ? 'Done' : 'Review',
    value: value,
    placeholder: 'Choose a stage',
    canUnselect: true,
    onChanged: (n) {
      widget.events.add(n);
      if (n != 13) setState(() => value = n);
    },
  );
}

class ChoiceProbe extends StatefulWidget {
  final List<String> events;
  const ChoiceProbe(this.events, {super.key});
  @override
  State<ChoiceProbe> createState() => _ChoiceProbeState();
}

class _ChoiceProbeState extends State<ChoiceProbe> {
  static const rows = [
    ComboboxOption(value: 1, label: 'Morning', group: 'Time'),
    ComboboxOption(
      value: 2,
      label: 'Evening',
      subtitle: 'Late shift',
      group: 'Time',
    ),
    ComboboxOption(value: 3, label: 'Overnight', disabled: true),
  ];
  String query = '';
  bool open = false, accepted = false;
  final values = <int>[1];
  @override
  Widget build(BuildContext context) => Collection(
    children: [
      ArcaneSelectDialog<int>(
        label: 'Session',
        options: rows,
        values: values.toList(),
        multiSelect: true,
        searchable: true,
        searchQuery: query,
        isOpen: open,
        clearable: true,
        maxSelections: 2,
        searchPlaceholder: 'Find session',
        filteredOptions: query == 'pm' ? [rows[1]] : [],
        onSearchChange: (text) => setState(() {
          query = text;
        }),
        onToggle: () => setState(() {
          open = !open;
          query = '';
        }),
        onSelect: (n) => setState(() {
          widget.events.add('option $n');
          if (!values.remove(n)) values.add(n);
        }),
        onClear: () => setState(() {
          widget.events.add('clear');
          values.clear();
          accepted = true;
        }),
      ),
      if (accepted)
        ArcaneToastRegion(
          maxVisible: 2,
          position: ToastPosition.bottomLeft,
          toasts: [
            ArcaneToast(
              message: 'Cleared',
              duration: 1,
              onClose: () => setState(() {
                widget.events.add('dismiss');
                accepted = false;
              }),
              action: ToastAction(
                label: 'Inspect',
                onPressed: () => widget.events.add('action'),
              ),
            ),
            const ArcaneToast(message: 'Waiting'),
            const ArcaneToast(message: 'Deferred'),
          ],
        ),
    ],
  );
}

/// Keep the signal mounted while changing intensity and pausing a subtree.
class MotionProbe extends StatefulWidget {
  final List<double> samples;
  final AsciiFieldController controller;
  const MotionProbe(this.samples, this.controller, {super.key});
  @override
  State<MotionProbe> createState() => _MotionProbeState();
}

class _MotionProbeState extends State<MotionProbe> {
  bool enabled = false;
  double intensity = .25;
  @override
  Widget build(BuildContext context) => AsciiMotionScope(
    enabled: enabled,
    intensity: intensity,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          children: [
            Button(
              label: 'Toggle effects',
              onPressed: () => setState(() => enabled = !enabled),
            ),
            Button(
              label: 'Full intensity',
              onPressed: () => setState(() => intensity = 1),
            ),
          ],
        ),
        const AsciiText('Character reveal'),
        AsciiField(
          controller: widget.controller,
          height: 96,
          label: 'Motion field',
          interaction: AsciiInteraction.disperse,
        ),
        AsciiSignal(
          label: 'Motion signal',
          columns: 12,
          sample: (seconds) {
            widget.samples.add(seconds);
            return .5;
          },
        ),
      ],
    ),
  );
}
