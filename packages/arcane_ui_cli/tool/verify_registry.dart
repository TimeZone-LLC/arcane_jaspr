// Smoke-test the installed executable and hosted dependency graph without
// publishing packages or changing the developer's global executable list.
import 'dart:convert';
import 'dart:io';

import 'package:arcane_ui_cli/src/flutter_tests.dart';
import 'package:arcane_ui_cli/src/distribution.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

const names = [...frameworkPackages, 'arcane_ui_cli'];

String localHosts(String manifest, Uri registry) {
  return manifest.replaceAllMapped(
    RegExp(r'^  (arcane_ui\w*): (\^[^\s]+)$', multiLine: true),
    (match) {
      final name = match[1]!;
      if (!names.contains(name)) throw StateError('Unexpected sibling $name');
      return "  $name: {hosted: '$registry', version: '${match[2]}'}";
    },
  );
}

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    throw ArgumentError('Pass a directory created by tool/stage.dart');
  }
  final stage = p.absolute(args.single);
  final temp = Directory.systemTemp.createTempSync('arcane_registry_');
  final cache = p.join(temp.path, 'cache');
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final registry = Uri.parse('http://127.0.0.1:${server.port}');
  final metadata = <String, String>{};
  final archives = <String, ({String package, File file})>{};
  final downloaded = <String>{};
  Future<void> run(String dir, List<String> command) async {
    stdout.writeln(command.join(' '));
    final process = await Process.start(
      command.first,
      command.skip(1).toList(),
      workingDirectory: dir,
      environment: {'PUB_CACHE': cache, 'COPYFILE_DISABLE': '1'},
      mode: ProcessStartMode.inheritStdio,
      runInShell: Platform.isWindows,
    );
    if (await process.exitCode != 0) throw StateError('Failed in $dir');
  }

  try {
    for (final name in names) {
      final source = p.join(stage, name);
      final spec = File(p.join(source, 'pubspec.yaml')).readAsStringSync();
      final manifest = localHosts(spec, registry);
      final data = loadYaml(manifest) as YamlMap;
      if (data['name'] != name || data.containsKey('dependency_overrides')) {
        throw StateError('Invalid staged manifest for $name');
      }
      // Serve only the staged sources and the temporary manifest. Do not
      // include lockfiles or path overrides left by other verification runs.
      File(p.join(temp.path, 'pubspec.yaml')).writeAsStringSync(manifest);
      final archive = File(p.join(temp.path, '$name.tar.gz'));
      await run(source, [
        'tar',
        '-czf',
        archive.path,
        'LICENSE',
        'README.md',
        'CHANGELOG.md',
        'lib',
        if (Directory(p.join(source, 'bin')).existsSync()) 'bin',
        '-C',
        temp.path,
        'pubspec.yaml',
      ]);
      final url = '/archives/$name.tar.gz';
      archives[url] = (package: name, file: archive);
      final entry = {
        'version': data['version'],
        'pubspec': data,
        'archive_url': '$registry$url',
      };
      metadata['/api/packages/$name'] = jsonEncode({
        'name': name,
        'latest': entry,
        'versions': [entry],
      });
    }
    server.listen((request) async {
      final path = request.uri.path;
      final response = request.response;
      final archive = archives[path];
      final description = metadata[path];
      if (archive != null) {
        downloaded.add(archive.package);
        response.headers.contentType = ContentType.binary;
        await response.addStream(archive.file.openRead());
      } else if (description != null) {
        response.headers.contentType = ContentType.json;
        response.write(description);
      } else {
        response.statusCode = HttpStatus.notFound;
      }
      await response.close();
    });
    await run(temp.path, [
      'dart',
      'pub',
      'global',
      'activate',
      '--hosted-url',
      '$registry',
      'arcane_ui_cli',
    ]);
    final cli = ['dart', 'pub', 'global', 'run', 'arcane_ui_cli:arcane'];
    await run(temp.path, [...cli, 'create', 'field_notes', '--ci', '--no-pub']);
    final app = p.join(temp.path, 'field_notes');
    for (final part in ['app', 'web', 'native']) {
      final dir = p.join(app, part);
      final file = File(p.join(dir, 'pubspec.yaml'));
      final original = file.readAsStringSync();
      final manifest = localHosts(original, registry);
      if (original == manifest ||
          File(p.join(dir, 'pubspec_overrides.yaml')).existsSync()) {
        throw StateError('Expected hosted dependencies for $part');
      }
      file.writeAsStringSync(manifest);
      await run(dir, [part == 'native' ? 'flutter' : 'dart', 'pub', 'get']);
      final lock =
          loadYaml(
                File(p.join(dir, 'pubspec.lock')).readAsStringSync(),
              )['packages']
              as YamlMap;
      for (final name in names.where(lock.containsKey)) {
        final dependency = lock[name];
        if (dependency['source'] != 'hosted' ||
            dependency['description']['url'] != '$registry') {
          throw StateError('Unexpected package source for $name in $part');
        }
      }
    }
    if (!downloaded.containsAll(names)) {
      throw StateError(
        'Missing packages: ${names.toSet().difference(downloaded)}',
      );
    }
    // Exercise the installed CLI with both libraries resolved, then run the
    // converted file in the generated app with only its shared dependencies.
    final legacy = Directory(p.join(temp.path, 'migration sample'))
      ..createSync();
    final root = await frameworkRoot();
    File(p.join(legacy.path, 'pubspec.yaml')).writeAsStringSync('''
name: migration_sample
publish_to: none
environment:
  sdk: ^3.13.0
dependencies:
  arcane_jaspr:
    path: ${jsonEncode(root)}
  arcane_jaspr_minimalism:
    path: ${jsonEncode(p.join(root, 'packages', 'arcane_jaspr_minimalism'))}
  arcane_ui:
    hosted: '$registry'
dependency_overrides:
  arcane_jaspr:
    path: ${jsonEncode(root)}
  arcane_jaspr_shadcn:
    path: ${jsonEncode(p.join(root, 'packages', 'arcane_jaspr_shadcn'))}
''');
    final sample = File(p.join(legacy.path, 'controls.dart'));
    const original = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
import 'package:arcane_jaspr_minimalism/arcane_jaspr_minimalism.dart' as m show MinimalismText, MinimalismTextMotion, MinimalismOrbit, MinimalismDatum, MinimalismReveal, MinimalismStylesheet;

void main() {
  const ui.AToast noticeAlias = ui.AToast(message:'Saved');
  const ui.SelectInput selectAlias = ui.SelectInput(options:[],label:'Topic');
  if (noticeAlias.duration != 4000 || selectAlias.fullWidth || selectAlias.label != 'Topic') {
    throw StateError('Migration changed the aliased controls');
  }
  const heading = m.MinimalismText('Plan', motion:m.MinimalismTextMotion.typewriter);
  const reveal = m.MinimalismReveal(child:heading);
  const orbit = m.MinimalismOrbit(children:[reveal,m.MinimalismDatum(label:'Steps',value:'3')]);
  const screen = ui.ArcaneThemeProvider(stylesheet:m.MinimalismStylesheet(),child:orbit);
  if (screen.brightness != ui.Brightness.dark || screen.child != orbit) {
    throw StateError('Migration changed theme brightness or content');
  }
  if (orbit.children.length != 2 || heading.motion.name != 'typewriter' || reveal.duration.inMilliseconds != 700) {
    throw StateError('Migration changed Minimalism content or timing');
  }
  int changes = 0;
  var openings = 0;
  final choices = <ui.FlexiCardItem>[
    ui.FlexiCardItem(icon:ui.ArcaneIcon.house(),shortText:'Home',longText:'Go home',onTap:()=>openings++),
    ui.FlexiCardItem(icon:ui.ArcaneIcon.save(),shortText:'Notes',longText:'See drafts',href:'/notes'),
  ];
  final ui.FlexiCardsProps full = ui.FlexiCardsProps(items:choices,widthPostLock:'300px',minCardWidth:'160px');
  final ui.FlexiCardsSimpleProps simple = ui.FlexiCardsSimpleProps(items:choices,gap:'8px');
  full.items.first.onTap!();
  if(openings!=1 || simple.items.last.href!='/notes' || full.items.first.shortText!='Home') {
    throw StateError('Migration changed the card choices');
  }
  const ui.SpecRowProps spec = ui.SpecRowProps(label:'Storage',value:'8 GB',fontSize:'16px');
  final larger = spec.copyWith(value:'16 GB',highlight:true,valueColor:'#154');
  const ui.SlotCounterCardProps card = ui.SlotCounterCardProps(counter:ui.SlotCounterProps(fixedValue:8),showBorder:true,padding:'8px');
  final ui.SlotCounterRowProps row = ui.SlotCounterRowProps(counters:[card.counter],gap:'12px',justifyContent:'flex-start');
  if (larger.label != 'Storage' || !larger.highlight || larger.value != '16 GB' ||
      !card.showBorder || !row.wrap || row.counters.single.fixedValue != 8) {
    throw StateError('Migration changed a specification or counter');
  }
  const ui.CheckItemProps item = ui.CheckItemProps(text:'Notes', icon:ui.CheckStyle.plus, gap:'4px');
  const ui.CheckListProps list = ui.CheckListProps(
    items: ['First', 'Second'], icon: ui.CheckStyle.arrow, textColor:'#234', alignItems:'flex-end',
  );
  const ui.FeatureRowProps feature = ui.FeatureRowProps(feature:'Reports', iconSize:'22px');
  final excluded = feature.copyWith(included:false, excludedColor:'#e18', tooltip:'Pro only');
  if (list.items.last != 'Second' || list.icon.name != 'arrow' || item.icon.name != 'plus' ||
      excluded.included || excluded.tooltip != 'Pro only' || excluded.feature != 'Reports') {
    throw StateError('Migration changed list or feature information');
  }
  const ui.DrawerProps drawer = ui.DrawerProps(
    isOpen: false,
    width: 'min(28rem, 100% - 2rem)',
    height: 'clamp(200px, 50vh + 8px, 90%)',
    child: ui.Text('Reports'),
  );
  if (drawer.width != 'min(28rem, 100% - 2rem)' || drawer.height != 'clamp(200px, 50vh + 8px, 90%)') {
    throw StateError('Migration changed the responsive drawer');
  }
  final ui.RadioGroupProps<num> group = ui.RadioGroupProps<num>(
    id: 'review-mode',
    options: <ui.RadioOptionProps<num>>[ui.RadioOptionProps<num>(value: 3, label: 'Three')],
    onChanged: (value) => changes += value.toInt(),
  );
  group.onChanged!(group.options.single.value);
  const ui.ToggleSwitchProps flag = ui.ToggleSwitchProps(
    id: 'logical', controlId: 'enabled', describedBy: 'hint notes', invalid: true, value: true,
  );
  const ui.NativeSelectProps teamField = ui.NativeSelectProps(
    id: 'team', describedBy: 'help', invalid: true, options: [],
  );
  if (flag.id != 'logical' || flag.controlId != 'enabled' ||
      flag.describedBy != 'hint notes' || !flag.invalid ||
      teamField.describedBy != 'help' || !teamField.invalid) {
    throw StateError('Migration changed control IDs or validation');
  }
  final input = <String>[];
  final ui.OtpInputProps code = ui.OtpInputProps(
    length: 4, digits: const ['0', '', '4'], onInput: (i, text) => input.addAll([i.toString(), text]),
  );
  code.onInput!(1, '23');
  if (code.digits.join('-') != '0--4' || input.join() != '123') {
    throw StateError('Migration changed code positions');
  }
  const ui.PaginationProps customPages = ui.PaginationProps(
    currentPage: 4, totalPages: 9, pageNumbers: [2, null, 4, 8],
  );
  if (customPages.pageNumbers.join(',') != '2,null,4,8') {
    throw StateError('Migration changed the page list');
  }
  int? openMenu;
  final ui.MenubarProps commandsBar = ui.MenubarProps(
    openMenuIndex: 0, onMenuChange: (index) => openMenu = index,
    menus: const [ui.MenubarMenuProps(label: 'Review', items: [])],
  );
  commandsBar.onMenuChange!(commandsBar.openMenuIndex);
  if (commandsBar.menus[openMenu!].label != 'Review') {
    throw StateError('Migration changed the selected menu');
  }
  commandsBar.onMenuChange!(null);
  if (openMenu != null) throw StateError('Migration lost menu dismissal');
  const suggestions = ui.CommandProps(isOpen:true, groups:[
    ui.CommandGroupProps(items:[ui.CommandItemProps(label:'Create')]),
  ]);
  if (suggestions.filteredItems.isNotEmpty || suggestions.groups.single.items.single.label != 'Create') {
    throw StateError('Migration changed command suggestions');
  }
  final recorded = <String>[];
  final ui.CommandProps commands = ui.CommandProps(
    isOpen: true, externalFilter: true, searchQuery: 'notes',
    groups: [ui.CommandGroupProps(heading: 'Tasks', items: [
      ui.CommandItemProps(label: 'Details', onSelect: () => recorded.add('open')),
    ])],
    filteredItems: const [ui.CommandItemProps(label: 'Details')],
    onSearch: recorded.add,
    onSelectItem: (ui.CommandItemProps entry) => entry.onSelect?.call(),
  );
  commands.onSearch!(commands.searchQuery);
  commands.onSelectItem!(commands.groups.single.items.single);
  if (recorded.join(',') != 'notes,open' || commands.filteredItems.single.label != 'Details') {
    throw StateError('Migration changed command dispatch');
  }
  final selected = <String>[];
  for (final mode in ui.ToggleGroupSelectionType.values) {
    final ui.ToggleGroupProps topics = ui.ToggleGroupProps(
      type: mode, id: 'topics',
      items: const [ui.ToggleGroupItemProps(value: 'Design', child: ui.Text('Design'))],
      value: 'Design', values: const {'Research', 'Design'},
      onChanged: (value) => selected.add(value ?? 'None'),
      onMultiChanged: (values) => selected.add(values.join('+')),
    );
    if (topics.type == ui.ToggleGroupSelectionType.single) {
      topics.onChanged!(topics.value);
    } else {
      topics.onMultiChanged!(topics.values!);
    }
  }
  if (selected.join(',') != 'Design,Research+Design') {
    throw StateError('Migration changed selection modes');
  }
  double offset = 0;
  final ui.VirtualScrollProps<int> records = ui.VirtualScrollProps<int>(
    items: List.generate(10000, (i) => i + 1),
    itemHeight: 52, height: '220px', overscan: 2, scrollTop: 5200,
    itemBuilder: (_, record, _) => ui.Text(record.toString()),
    onScroll: (value) => offset = value,
  );
  records.onScroll!(records.scrollTop + records.itemHeight);
  if (offset != 5252 || records.overscan != 2 || records.items.last != 10000) {
    throw StateError('Migration changed the virtual list');
  }
  const ui.FlowProps layout = ui.FlowProps(
    direction: ui.Axis.vertical, rowGap: 0, reverse: true,
    mainAxisAlignment: ui.MainAxisAlignment.end,
    children: [ui.Text('First')],
  );
  final ui.TabsProps tabs = ui.TabsProps(
    tabs: [ui.TabItemProps(label: 'First', content: ui.Text('Panel'))],
    selectedIndex: 0, onChanged: (index) => changes += index + 1,
  );
  tabs.onChanged!(tabs.selectedIndex!);
  if (!layout.reverse || layout.direction != ui.Axis.vertical || layout.children.length != 1) {
    throw StateError('Migration changed layout behavior');
  }
  const ui.SheetProps sheet = ui.SheetProps(
    isOpen: true, child: ui.Text('Body'), size: ui.SheetSizeVariant.sm,
  );
  final ui.AccordionProps questions = ui.AccordionProps(
    openItems: {0}, items: [ui.AccordionItemProps(title: 'Help', accentColor: '#456')],
    onToggle: (index, open) { if (!open) changes += index + 1; },
  );
  questions.onToggle!(questions.openItems!.single, false);
  if (sheet.position.name != 'right' || sheet.size.name != 'sm') {
    throw StateError('Migration changed the edge or size preset');
  }
  var toggles = 0;
  final ui.FloatingProps hint = ui.FloatingProps(
    trigger: ui.Text('Help'), triggerType: ui.FloatingTrigger.click,
    textContent: 'Details', passThrough: true, onToggle: () => toggles++,
  );
  hint.onToggle!();
  if (toggles != 1 || !hint.passThrough || !hint.isTextTooltip) {
    throw StateError('Migration changed floating interactions');
  }
  var requests = 0;
  final ui.SidebarProps sidebar = ui.SidebarProps(
    isCollapsed: true, children: [], onToggleCollapse: () => requests++,
  );
  sidebar.onToggleCollapse!();
  final ui.SliderProps limits = ui.SliderProps(
    min: 2, max: 10, isRange: sidebar.isCollapsed, rangeMax: 6,
    onRangeChanged: (low, high) => requests += (high - low).toInt(),
  );
  limits.onRangeChanged!(limits.rangeMin ?? limits.min, limits.rangeMax ?? limits.max);
  if (requests != 5 || !limits.isRange || limits.value != 0 || limits.rangeMin != null) {
    throw StateError('Migration changed sidebar or slider inputs');
  }
  final stamp = DateTime(2026, 4, 7);
  final grid = ui.CalendarProps(
    id: 'review-days', displayMonth: stamp, onSelectDate: (day) => changes += day.day,
  );
  final date = ui.DatePickerProps(
    isOpen: true, calendarProps: grid, displayText: 'April visit',
    size: ui.DatePickerSizeVariant.lg, onClear: () => changes++,
  );
  final time = ui.TimePickerProps(
    value: null, displayText: 'Noon', disabled: false, clearable: true,
    size: ui.ComponentSize.md, use24Hour: false, minuteInterval: 15,
    isOpen: true, selectedHour: 12, selectedMinute: 30, isPM: true,
    onSelectMinute: (minute) => changes += minute,
  );
  if (group.id != 'review-mode' || grid.id != 'review-days') {
    throw StateError('Migration changed control IDs');
  }
  grid.onSelectDate!(stamp);
  date.onClear!();
  time.onSelectMinute!(time.selectedMinute);
  if (date.size.name != 'lg' || time.displayText != 'Noon') {
    throw StateError('Migration changed picker settings');
  }
  const choice = ui.SelectOptionProps<int>(label: 'Late', value: 2, subtitle: 'Evening');
  final select = ui.SelectProps<int>(
    options: [choice], searchable: true, searchQuery: 'pm', filteredOptions: [choice],
    onToggle: () {}, onSearchChange: (text) {}, onSelect: (item) => changes += item,
  );
  select.onSelect!(select.filteredOptions.single.value);
  const notices = ui.ToastContainerProps(
    position: ui.ToastPosition.bottomLeft, edgeOffset: 13, passThrough: true,
    toasts: [ui.ToastProps(message: 'Saved'), ui.ToastProps(message: 'Queued', isHovered: true)],
  );
  if (notices.toasts.first.message != 'Saved' || notices.edge != 13 || !notices.passThrough || !notices.toasts.last.isHovered) {
    throw StateError('Migration changed the notification list');
  }
  final pager = ui.PaginationProps(currentPage: 1, totalPages: 3, size: ui.PaginationSizeVariant.lg);
  final progress = ui.ProgressProps(indicatorColor: '#abcdef');
  if (changes != 45 || pager.pageNumbers.isNotEmpty || pager.size.name != 'lg' || pager.nextText != '->' || progress.value != 0) {
    throw StateError('Migration changed control behavior');
  }
}
""";
    sample.writeAsStringSync(original);
    await run(legacy.path, ['dart', 'pub', 'get']);
    await run(legacy.path, ['dart', 'run', 'controls.dart']);
    // A project class can accept the same arguments as the shared control.
    // Analysis succeeds in that case, but writing would change the action.
    final conflict = File(p.join(legacy.path, 'conflict.dart'));
    const collision = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
class CommandItem {
  const CommandItem({required String label});
}
const action = CommandItemProps(label: 'Open');
""";
    conflict.writeAsStringSync(collision);
    final rejected = await Process.run(
      cli.first,
      [...cli.skip(1), 'migrate', 'conflict.dart', '--write'],
      workingDirectory: legacy.path,
      environment: {'PUB_CACHE': cache},
      runInShell: Platform.isWindows,
    );
    if (rejected.exitCode == 0 ||
        !rejected.stderr.toString().contains(
          'resolve CommandItem from arcane_ui',
        ) ||
        conflict.readAsStringSync() != collision) {
      throw StateError(
        'Expected a name conflict without a write. ${rejected.stderr}',
      );
    }
    stdout.writeln(
      'Installed CLI rejected a shadowed command without writing.',
    );
    final migrate = [...cli, 'migrate', 'controls.dart'];
    final preview = await Process.run(
      migrate.first,
      migrate.skip(1).toList(),
      workingDirectory: legacy.path,
      environment: {'PUB_CACHE': cache},
      runInShell: Platform.isWindows,
    );
    if (preview.exitCode != 0 || sample.readAsStringSync() != original) {
      throw StateError(
        'Migration preview failed or modified the original. ${preview.stderr}',
      );
    }
    await run(legacy.path, [...migrate, '--write']);
    final converted = sample.readAsStringSync();
    if (converted != preview.stdout ||
        !converted.contains(
          "package:arcane_ui/arcane_ui.dart' as m show MinimalismText",
        ) ||
        !converted.contains(
          'ui.ArcaneThemeProvider(theme:m.ArcaneTheme.minimalism,child:orbit)',
        ) ||
        !converted.contains('ui.ArcaneToast noticeAlias = ui.ArcaneToast(') ||
        !converted.contains('ui.ArcaneSelect selectAlias = ui.ArcaneSelect(') ||
        !converted.contains('ui.ArcaneCheckItem item') ||
        !converted.contains('ui.ArcaneCheckList list') ||
        !converted.contains('ui.ArcaneFeatureRow feature') ||
        !converted.contains('ui.ArcaneDrawer drawer') ||
        !converted.contains('ui.ArcaneRadioGroup<num>') ||
        !converted.contains('ui.ArcaneOtpInput.indexed(') ||
        !converted.contains('ui.ArcanePagination customPages') ||
        !converted.contains('ui.ArcaneMenubar commandsBar') ||
        !converted.contains(
          'ui.ArcaneCommand.controlled(filteredItems: const [],',
        ) ||
        !converted.contains('ui.ArcaneToggleSwitch flag') ||
        !converted.contains('ui.ArcaneSelect teamField') ||
        !converted.contains('ui.ArcaneVirtualScroll<int>') ||
        !converted.contains('ui.ArcaneToggleGroup.controlled(') ||
        !converted.contains('ui.ToggleGroupType.values') ||
        !converted.contains('ui.Wrap.gaps(gap: 8,') ||
        !converted.contains('alignment: ui.WrapAlignment.end') ||
        !converted.contains('ui.ArcaneCalendar.controlled(') ||
        !converted.contains('ui.ArcaneDatePicker.controlled(') ||
        !converted.contains('calendar: grid') ||
        !converted.contains('ui.ArcaneHoverCard.controlled(') ||
        !converted.contains('ui.ArcaneSidebar.controlled(') ||
        !converted.contains('ui.ArcaneSlider.controlled(') ||
        !converted.contains('ui.ArcaneTimePicker.controlled(') ||
        !converted.contains('ui.ArcaneSelectDialog<int>(') ||
        !converted.contains('ui.ArcaneToastRegion(') ||
        !converted.contains('ui.ArcaneToast.controlled(') ||
        !converted.contains('ui.ArcaneTabs.controlled(') ||
        !converted.contains('ui.ArcaneAccordion.indexed(') ||
        !converted.contains('ui.ArcaneSheet(position: .right,') ||
        !converted.contains('ui.Color(0xff445566)') ||
        !converted.contains('ui.Color(0xffabcdef)')) {
      throw StateError(
        'Expected a typed conversion matching the migration preview',
      );
    }
    await run(legacy.path, [...migrate, '--write']);
    if (sample.readAsStringSync() != converted) {
      throw StateError('Repeated migration changed the file');
    }
    final shared = p.join(app, 'app');
    sample.copySync(p.join(shared, 'lib', 'controls.dart'));
    await run(shared, ['dart', 'run', 'lib/controls.dart']);
    stdout.writeln(
      'The installed CLI migrated renderer inputs into the generated shared app.',
    );
    await run(app, [...cli, 'check']);
    await run(p.join(app, 'app'), ['dart', 'run', 'tool/verify.dart']);
    await run(p.join(app, 'web'), ['dart', 'test']);
    await verifyFlutterTests(p.join(app, 'native'), run);
    stdout.writeln(
      'All seven packages installed and the generated application passed.',
    );
  } finally {
    await server.close(force: true);
    temp.deleteSync(recursive: true);
  }
}
