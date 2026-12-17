import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:path/path.dart' as p;

Future<Map<String, Element>> exportsOf(String path, {String? project}) async {
  final absolute = p.normalize(p.absolute(path));
  final context = project == null ? absolute : p.normalize(p.absolute(project));
  final collection = AnalysisContextCollection(includedPaths: [context]);
  try {
    final session = collection.contextFor(context).currentSession;
    final result = await session.getResolvedLibrary(absolute);
    if (result is! ResolvedLibraryResult) {
      throw StateError('Cannot resolve $path');
    }
    final symbols = result.element.exportNamespace.definedNames2;
    if (symbols.isEmpty) {
      throw StateError('Empty API for $path. Run pub get first.');
    }
    return Map.of(symbols);
  } finally {
    await collection.dispose();
  }
}

// Map each renderer input by both declaring library and class name.
const _inputs = <String, (String, String)>{
  'AccordionItemProps': ('accordion', 'ArcaneAccordionItem'),
  'AccordionProps': ('accordion', 'ArcaneAccordion'),
  'AlertDialogProps': ('confirm_dialog', 'ArcaneAlertDialog'),
  'AlertProps': ('alert', 'ArcaneAlert'),
  'ArcaneScaffoldProps': ('scaffold', 'ArcaneScaffold'),
  'AspectRatioProps': ('aspect_ratio', 'ArcaneAspectRatio'),
  'AvatarProps': ('avatar', 'ArcaneAvatar'),
  'BreadcrumbItemProps': ('breadcrumbs', 'BreadcrumbItem'),
  'BreadcrumbsProps': ('breadcrumbs', 'ArcaneBreadcrumbs'),
  'ButtonGroupProps': ('button_panel', 'ButtonGroup'),
  'ButtonPanelProps': ('button_panel', 'ButtonPanel'),
  'ButtonProps': ('button', 'Button'),
  'CTACardProps': ('cta_card', 'CtaCard'),
  'CalendarProps': ('calendar', 'ArcaneCalendar'),
  'CardProps': ('card', 'Card'),
  'CenterProps': ('flow', 'Center'),
  'ChartPointProps': ('chart', 'ArcaneChartPoint'),
  'ChartProps': ('chart', 'ArcaneChart'),
  'CheckItemProps': ('check_list', 'ArcaneCheckItem'),
  'CheckListProps': ('check_list', 'ArcaneCheckList'),
  'CheckboxProps': ('checkbox', 'ArcaneCheckbox'),
  'CircularProgressProps': ('progress', 'ArcaneCircularProgress'),
  'ColumnProps': ('flow', 'Column'),
  'CommandGroupProps': ('command', 'CommandGroup'),
  'CommandItemProps': ('command', 'CommandItem'),
  'CommandProps': ('command', 'ArcaneCommand'),
  'ConfirmDialogProps': ('confirm_dialog', 'ArcaneConfirmDialog'),
  'ContextMenuProps': ('context_menu', 'ArcaneContextMenu'),
  'CycleButtonProps': ('cycle_button', 'ArcaneCycleButton'),
  'DataColumnProps': ('data_table', 'DataColumn'),
  'DataTableProps': ('data_table', 'DataTable'),
  'DatePickerProps': ('date_picker', 'ArcaneDatePicker'),
  'DialogProps': ('dialog', 'ArcaneDialog'),
  'DirectionProps': ('direction', 'ArcaneDirection'),
  'DisclosureGroupProps': ('disclosure', 'ArcaneDisclosureGroup'),
  'DisclosureItemProps': ('disclosure', 'ArcaneDisclosureItem'),
  'DisclosureProps': ('disclosure', 'ArcaneDisclosure'),
  'DrawerProps': ('drawer', 'ArcaneDrawer'),
  'DropdownMenuProps': ('dropdown_menu', 'ArcaneDropdownMenu'),
  'EmptyStateProps': ('empty_state', 'ArcaneEmptyState'),
  'ExpandedProps': ('flow', 'Expanded'),
  'FeatureCardProps': ('feature_card', 'FeatureCard'),
  'FeatureRowProps': ('check_list', 'ArcaneFeatureRow'),
  'FieldWrapperProps': ('field_wrapper', 'ArcaneFieldWrapper'),
  'FlexiCardsProps': ('flexi_cards', 'ArcaneFlexiCards'),
  'FlexiCardsSimpleProps': ('flexi_cards', 'ArcaneFlexiCardsSimple'),
  'FloatingProps': ('floating', 'ArcaneHoverCard'),
  'FlowProps': ('flow', 'Wrap'),
  'FormProps': ('field_wrapper', 'ArcaneForm'),
  'FormSectionProps': ('field_wrapper', 'ArcaneFormSection'),
  'GalleryProps': ('gallery', 'ArcaneGallery'),
  'GapProps': ('gutter', 'ArcaneGap'),
  'GutterProps': ('gutter', 'Gutter'),
  'IconCardProps': ('feature_card', 'IconCard'),
  'InlineHeroBannerProps': ('promo', 'ArcaneInlineHeroBanner'),
  'InputGroupProps': ('field_wrapper', 'ArcaneInputGroup'),
  'ItemProps': ('item', 'ArcaneItem'),
  'KbdProps': ('kbd', 'ArcaneKbd'),
  'KeyValueTableProps': ('static_table', 'KeyValueTable'),
  'LoadingSpinnerProps': ('progress', 'ArcaneLoadingSpinner'),
  'MenubarMenuProps': ('menubar', 'ArcaneMenubarMenu'),
  'MenubarProps': ('menubar', 'ArcaneMenubar'),
  'NativeSelectOptionProps': ('native_select', 'ArcaneSelectOption'),
  'NativeSelectProps': ('native_select', 'ArcaneSelect'),
  'OtpInputProps': ('otp_input', 'ArcaneOtpInput'),
  'PaddingWrapperProps': ('flow', 'Padding'),
  'PaginationProps': ('pagination', 'ArcanePagination'),
  'PricingCardProps': ('pricing_card', 'PricingCard'),
  'PricingGridProps': ('pricing_card', 'PricingGrid'),
  'ProgressProps': ('progress', 'ArcaneProgressBar'),
  'RadioGroupProps': ('radio_group', 'ArcaneRadioGroup'),
  'RadioOptionProps': ('radio_group', 'RadioOption'),
  'RatingStarsSimpleProps': ('testimonial_card', 'RatingStars'),
  'ResizableProps': ('resizable', 'ArcaneResizable'),
  'RowProps': ('flow', 'Row'),
  'ScrollAreaProps': ('scroll_area', 'ArcaneScrollArea'),
  'ScrollRailLayoutProps': ('scroll_rail', 'ArcaneScrollRailLayout'),
  'ScrollRailProps': ('scroll_rail', 'ArcaneScrollRail'),
  'SelectOptionProps': ('select', 'ComboboxOption'),
  'SelectProps': ('select', 'ArcaneSelectDialog'),
  'SeparatorProps': ('separator', 'ArcaneSeparator'),
  'SheetProps': ('dialog', 'ArcaneSheet'),
  'SidebarGroupProps': ('sidebar', 'ArcaneSidebarGroup'),
  'SidebarItemProps': ('sidebar', 'ArcaneSidebarItem'),
  'SidebarProps': ('sidebar', 'ArcaneSidebar'),
  'SidebarSectionProps': ('sidebar', 'ArcaneSidebarSection'),
  'SidebarSubMenuProps': ('sidebar', 'ArcaneSidebarSubMenu'),
  'SizedBoxProps': ('flow', 'SizedBox'),
  'SkeletonProps': ('skeleton', 'ArcaneSkeleton'),
  'SliderProps': ('slider', 'ArcaneSlider'),
  'SlotCounterCardProps': ('slot_counter', 'ArcaneSlotCounterCard'),
  'SlotCounterProps': ('slot_counter', 'ArcaneSlotCounter'),
  'SlotCounterRowProps': ('slot_counter', 'ArcaneSlotCounterRow'),
  'SpacerProps': ('flow', 'Spacer'),
  'SpecRowProps': ('spec_row', 'ArcaneSpecRow'),
  'StatCardProps': ('stat_card', 'StatCard'),
  'StatCardRowProps': ('stat_card', 'StatCardRow'),
  'StaticTableProps': ('static_table', 'StaticTable'),
  'StatusBadgeProps': ('status_badge', 'ArcaneStatusBadge'),
  'TabBarItemProps': ('tabs', 'ArcaneTabBarItem'),
  'TabBarProps': ('tabs', 'ArcaneTabBar'),
  'TabItemProps': ('tabs', 'ArcaneTabItem'),
  'TabsProps': ('tabs', 'ArcaneTabs'),
  'TestimonialCardProps': ('testimonial_card', 'TestimonialCard'),
  'TextAreaProps': ('text_area', 'TextArea'),
  'TextInputProps': ('text_input', 'TextInput'),
  'TimePickerProps': ('time_picker', 'ArcaneTimePicker'),
  'ToastContainerProps': ('toast', 'ArcaneToastRegion'),
  'ToastProps': ('toast', 'ArcaneToast'),
  'ToggleButtonProps': ('cycle_button', 'ArcaneToggleButton'),
  'ToggleGroupItemProps': ('toggle_group', 'ToggleGroupItem'),
  'ToggleGroupProps': ('toggle_group', 'ArcaneToggleGroup'),
  'ToggleSwitchProps': ('toggle_switch', 'ArcaneToggleSwitch'),
  'ToolbarProps': ('button_panel', 'ArcaneToolbar'),
  'TopAnnouncementBarProps': ('promo', 'ArcaneTopAnnouncementBar'),
  'VirtualScrollProps': ('scroll_area', 'ArcaneVirtualScroll'),
};

/// Direct renderer imports use the same library list as resolved calls.
final _rendererLibraries = {
  for (final (module, _) in _inputs.values)
    'package:arcane_jaspr/core/props/${module}_props.dart',
};

bool isRendererLibrary(String uri) => _rendererLibraries.contains(uri);

String? _input(String type, String uri) {
  final entry = _inputs[type];
  if (entry == null ||
      uri != 'package:arcane_jaspr/core/props/${entry.$1}_props.dart') {
    return null;
  }
  return entry.$2;
}

// Match the typedef's library, even when the constructor is declared elsewhere.
const componentAliases = {
  'package:arcane_jaspr/component/promo/inline_hero_banner.dart': (
    'AInlineHeroBanner',
    'ArcaneInlineHeroBanner',
  ),
  'package:arcane_jaspr/component/promo/top_announcement_bar.dart': (
    'ATopAnnouncementBar',
    'ArcaneTopAnnouncementBar',
  ),
  'package:arcane_jaspr/component/dialog/toast.dart': ('AToast', 'ArcaneToast'),
  'package:arcane_jaspr/component/layout/resizable.dart': (
    'ResizablePanel',
    'ResizablePanelData',
  ),
  'package:arcane_jaspr/component/input/text_input.dart': (
    'SelectInput',
    'ArcaneSelect',
  ),
};

String? componentAlias(String name, String uri) {
  final pair = componentAliases[uri];
  return pair != null && name == pair.$1 ? pair.$2 : null;
}

// Resolve enum renames in both type annotations and static member accesses.
String? rendererEnum(String name, String uri) => switch ((name, uri)) {
  (
    'CalendarModeVariant',
    'package:arcane_jaspr/core/props/calendar_props.dart',
  ) =>
    'CalendarMode',
  (
    'OtpInputSizeVariant',
    'package:arcane_jaspr/core/props/otp_input_props.dart',
  ) =>
    'OtpInputSize',
  (
    'BreadcrumbSizeVariant',
    'package:arcane_jaspr/core/props/breadcrumbs_props.dart',
  ) =>
    'BreadcrumbSize',
  (
    'BreadcrumbSeparatorStyle',
    'package:arcane_jaspr/core/props/breadcrumbs_props.dart',
  ) =>
    'BreadcrumbSeparator',
  (
    'DatePickerSizeVariant',
    'package:arcane_jaspr/core/props/date_picker_props.dart',
  ) =>
    'DatePickerSize',
  ('SheetSizeVariant', 'package:arcane_jaspr/core/props/dialog_props.dart') =>
    'SheetSize',
  ('DirectionValue', 'package:arcane_jaspr/core/props/direction_props.dart') =>
    'ArcaneDirectionValue',
  (
    'PaginationStyleVariant',
    'package:arcane_jaspr/core/props/pagination_props.dart',
  ) =>
    'PaginationStyle',
  (
    'PaginationSizeVariant',
    'package:arcane_jaspr/core/props/pagination_props.dart',
  ) =>
    'PaginationSize',
  (
    'ToggleGroupSelectionType',
    'package:arcane_jaspr/core/props/toggle_group_props.dart',
  ) =>
    'ToggleGroupType',
  (
    'ToggleGroupSizeVariant',
    'package:arcane_jaspr/core/props/toggle_group_props.dart',
  ) =>
    'ToggleGroupSize',
  (
    'ToggleGroupVariantStyle',
    'package:arcane_jaspr/core/props/toggle_group_props.dart',
  ) =>
    'ToggleGroupVariant',
  _ => null,
};

String? rendererWidget(String symbol, String uri) {
  if (symbol == 'DateRangeValue()' &&
      uri == 'package:arcane_jaspr/core/props/calendar_props.dart') {
    return 'DateRange';
  }
  if (symbol == 'KeyValueRowData()' &&
      uri == 'package:arcane_jaspr/core/props/static_table_props.dart') {
    return 'KeyValueRow';
  }
  if (!symbol.endsWith('()')) return null;
  final parts = symbol.substring(0, symbol.length - 2).split('.');
  final input = _input(parts.first, uri);
  if (input == null) return null;
  if (symbol == 'OtpInputProps()') return 'ArcaneOtpInput.indexed';
  if (symbol == 'AccordionProps()') return 'ArcaneAccordion.indexed';
  if (symbol == 'FlowProps()') return 'Wrap.gaps';
  if (const {
    'CommandProps()',
    'DataTableProps()',
    'TabsProps()',
    'ToggleGroupProps()',
    'CalendarProps()',
    'DatePickerProps()',
    'TimePickerProps()',
    'FloatingProps()',
    'ToastProps()',
    'SidebarProps()',
    'SliderProps()',
  }.contains(symbol)) {
    return '$input.controlled';
  }
  if (parts.length == 1) return input;
  return switch (symbol) {
    'KbdProps.key()' => 'ArcaneKbd',
    'FeatureCardProps.accented()' ||
    'PricingCardProps.compact()' ||
    'KbdProps.combo()' ||
    'SliderProps.range()' ||
    'SlotCounterProps.currency()' ||
    'SlotCounterProps.latency()' ||
    'SlotCounterProps.percentage()' => '$input.${parts.last}',
    _ => null,
  };
}

String? rendererGuidance(String type, String uri) => _input(type, uri);

// These declarations intentionally live outside the shared public namespace.
// Resolve by library as well as name so unrelated renderer types stay distinct.
String? _migrationTarget(String name, String uri) => switch ((name, uri)) {
  (
    'ArcaneApp' || 'ArcaneWindow',
    'package:arcane_jaspr/component/support/app.dart',
  ) =>
    'host ArcaneApp with shared Theme',
  (
    'ArcaneInfiniteCarousel.withClass()',
    'package:arcane_jaspr/component/collection/infinite_carousel.dart',
  ) =>
    'ArcaneInfiniteCarousel and Jaspr ArcaneApp.carouselTrackClasses',
  ('AsciiMotion', 'package:arcane_jaspr_ascii/src/motion_stub.dart') =>
    'AsciiMotionScope with host-managed frame callbacks',
  ('DateRangeValue', 'package:arcane_jaspr/core/props/calendar_props.dart') =>
    'DateRange',
  (final symbol, final origin) when isContentStylesheet(symbol, origin) =>
    'web stylesheet',
  ('toast', 'package:arcane_jaspr/component/dialog/toast_manager.dart') =>
    'own a ToastManager in screen state and dispose it with the screen',
  ('ObjectFit', 'package:arcane_jaspr/util/style_types/layout.dart') =>
    'BoxFit by member name, indices differ',
  ('StyleVariant', 'package:arcane_jaspr/core/shared/variants.dart') =>
    'choose ButtonVariant or a badge constructor for the specific control',
  (
    'SelectDropdownDirection',
    'package:arcane_jaspr/core/props/select_props.dart',
  ) =>
    'ArcaneSelectDialog or a host popover when placement matters',
  (
    'TextInputVariant',
    'package:arcane_jaspr/core/props/text_input_props.dart',
  ) =>
    'theme the TextInput or use a platform slot for custom input chrome',
  ('ArcaneFieldStyles', 'package:arcane_jaspr/component/form/field.dart') =>
    'web stylesheet',
  (
    'KeyValueRowData',
    'package:arcane_jaspr/core/props/static_table_props.dart',
  ) =>
    'KeyValueRow',
  ('IconSizeExtension', 'package:arcane_jaspr/component/view/icon.dart') =>
    'IconSize.pixels',
  ('Icons', 'package:arcane_jaspr/component/support/icons.dart') =>
    'ArcaneIcon',
  ('ArcaneRangeSlider', 'package:arcane_jaspr/component/input/slider.dart') =>
    'ArcaneSlider.range',
  _ =>
    componentAlias(name, uri) ??
        rendererEnum(name, uri) ??
        rendererWidget(name, uri) ??
        rendererGuidance(name, uri),
};

bool isContentStylesheet(String name, String uri) =>
    uri.startsWith('package:arcane_jaspr/util/content/') &&
    name.startsWith('arcane') &&
    name.endsWith('Styles');

// These original declarations produce CSS class lists, selectors, layout
// declarations or keyframe strings. Keep the serializer on the web host
// even when a shared layout can express the intent of an individual use.
bool _webStyle(String name, String uri) => switch ((name, uri)) {
  ('cx', 'package:arcane_jaspr/util/classes.dart') ||
  ('ArcaneColorOps', 'package:arcane_jaspr/util/style_types/colors.dart') ||
  (
    'arcaneTocTreeLinesCss',
    'package:arcane_jaspr/component/navigation/toc.dart',
  ) ||
  ('OutlinePreset', 'package:arcane_jaspr/util/style_types/borders.dart') ||
  ('WordBreak', 'package:arcane_jaspr/util/style_types/typography.dart') ||
  (
    'AnimationPreset' ||
        'Transform' ||
        'TransformOrigin' ||
        'PointerEvents' ||
        'Cursor',
    'package:arcane_jaspr/util/style_types/effects.dart',
  ) ||
  (
    'BackgroundClip' ||
        'BoxSizing' ||
        'Display' ||
        'FlexPreset' ||
        'FlexWrap' ||
        'GridAutoFlow' ||
        'GridColumns' ||
        'GridRows' ||
        'ObjectPosition' ||
        'Overflow' ||
        'OverflowAxis' ||
        'PlaceContent' ||
        'PlaceItems' ||
        'Position' ||
        'Size' ||
        'Visibility' ||
        'ZIndex',
    'package:arcane_jaspr/util/style_types/layout.dart',
  ) => true,
  _ => false,
};

String _classify(String name, String uri, bool counterpart) {
  final mapping = _migrationTarget(name, uri);
  // The original theme enums share a file with browser stylesheet code.
  if (counterpart &&
      uri == 'package:arcane_jaspr_ascii/src/ascii_stylesheet.dart' &&
      (name == 'AsciiPalette' || name == 'AsciiScheme')) {
    return 'adaptable';
  }
  // These declarations emit raw data attributes, JavaScript or CSS strings.
  // A Dart-only implementation does not make their output portable.
  if (mapping == 'web stylesheet' ||
      (!counterpart && _webStyle(name, uri)) ||
      (name == 'Win95LoaderPalette' &&
          uri == 'package:arcane_jaspr_win95/src/win95_loader_palette.dart') ||
      const {
        'package:arcane_jaspr/core/interaction/interaction_attrs.dart',
        'package:arcane_jaspr/core/interaction/interaction.dart',
        'package:arcane_jaspr/util/interactivity/arcane_scripts.dart',
        'package:arcane_jaspr/util/design_tokens.dart',
        'package:jaspr/src/stub/run_app_stub.dart',
      }.contains(uri)) {
    return 'web-specific';
  }
  if (mapping != null) return 'adaptable';
  if (RegExp(
        r'(dart:html|js_interop|package:web/|/dom/|stylesheet|/css|_web\.dart)',
      ).hasMatch(uri) ||
      RegExp(r'^(Css|Dom|Html|Web)').hasMatch(name)) {
    return 'web-specific';
  }
  if (RegExp(
    r'(Renderer|RenderBase|Camera|FilePicker|Clipboard|Storage|AuthService)',
  ).hasMatch(name)) {
    return 'native implementation';
  }
  if (counterpart ||
      RegExp(r'(Props|Widget|Component|Provider|State|Context|Route)')
          .hasMatch(name)) {
    return 'adaptable';
  }
  return 'portable candidate';
}

String _row(List<String> fields) => fields
    .map((v) => '"${v.replaceAll('"', '""').replaceAll('\n', ' ')}"')
    .join(',');
Iterable<File> dartFiles(String root) =>
    Directory(root)
        .listSync(recursive: true, followLinks: false)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

/// Collect the concrete dispatch checks used by the two host adapters.
class _Dispatch extends RecursiveAstVisitor<void> {
  final types = <String>{};
  @override
  void visitIsExpression(IsExpression node) {
    final type = node.type;
    if (node.notOperator == null &&
        type is NamedType &&
        type.importPrefix?.name.lexeme == 'a' &&
        node.expression.toSource() == 'w') {
      types.add(type.name.lexeme);
    }
    super.visitIsExpression(node);
  }
}

Set<String> _rendererTypes(File file) {
  final visitor = _Dispatch();
  parseString(content: file.readAsStringSync()).unit.accept(visitor);
  return visitor.types;
}

List<String> rendererMatrix(Map<String, Element> ui, File jaspr, File flutter) {
  final web = _rendererTypes(jaspr);
  final native = _rendererTypes(flutter);
  final rows = <String>[];
  for (final entry in ui.entries) {
    final element = entry.value;
    if (element is! ClassElement || element.isAbstract) continue;
    final chain = <String>[entry.key];
    for (
      var type = element.supertype;
      type != null;
      type = type.element.supertype
    ) {
      if (type.element.name == 'Widget') break;
      chain.add(type.element.name!);
    }
    if (!element.allSupertypes.any((type) => type.element == ui['Widget'])) {
      continue;
    }
    String renderer(Set<String> cases, String host) {
      final found = chain.where(cases.contains).firstOrNull;
      if (found == null) {
        throw StateError('Missing $host renderer for ${entry.key}');
      }
      return found;
    }

    rows.add(
      _row([entry.key, renderer(web, 'Jaspr'), renderer(native, 'Flutter')]),
    );
  }
  if (rows.isEmpty) throw StateError('No exported widgets found.');
  return rows;
}

Map<String, FormalParameterElement> _arguments(ConstructorElement constructor) {
  var position = 0;
  return {
    for (final parameter in constructor.formalParameters)
      (parameter.isNamed ? parameter.name! : '#${++position}'): parameter,
  };
}

String _comparison(
  String package,
  String name,
  ConstructorElement original,
  ConstructorElement shared,
) {
  final before = _arguments(original), after = _arguments(shared);
  final same = before.keys.toSet().intersection(after.keys.toSet());
  return _row([
    package,
    name,
    before.keys.where((key) => !after.containsKey(key)).join(', '),
    after.keys
        .where(
          (key) => after[key]!.isRequired && before[key]?.isRequired != true,
        )
        .join(', '),
    same
        .where(
          (key) =>
              before[key]!.type.getDisplayString() !=
              after[key]!.type.getDisplayString(),
        )
        .join(', '),
    same
        .where(
          (key) =>
              before[key]!.defaultValueCode != after[key]!.defaultValueCode,
        )
        .join(', '),
    shared.displayString(includePositionalParameterNames: true),
  ]);
}

/// Compare by name and index. An insertion can move unchanged members and
/// break applications that stored their indices.
({List<String> missing, List<String> added, List<String> moved}) enumChanges(
  List<String> before,
  List<String> after,
) {
  final indices = {for (final (i, name) in after.indexed) name: i};
  final original = before.toSet();
  return (
    missing: [
      for (final name in before)
        if (!indices.containsKey(name)) name,
    ],
    added: [
      for (final name in after)
        if (!original.contains(name)) name,
    ],
    moved: [
      for (final (i, name) in before.indexed)
        if (indices.containsKey(name) && indices[name] != i) name,
    ],
  );
}

String _enumRow(
  String package,
  String name,
  EnumElement source,
  String destination,
  Element? target,
) {
  final before = source.constants.map((c) => c.name!).toList();
  final after = target is EnumElement
      ? target.constants.map((c) => c.name!).toList()
      : <String>[];
  final changes = enumChanges(before, after);
  return _row([
    package,
    name,
    if (target != null) destination else '',
    if (target == null)
      'unmapped'
    else if (target is! EnumElement)
      'different kind'
    else if (changes.missing.isEmpty &&
        changes.added.isEmpty &&
        changes.moved.isEmpty)
      'same members'
    else
      'review',
    before.join(', '),
    after.join(', '),
    if (target is EnumElement) changes.missing.join(', ') else '',
    changes.added.join(', '),
    changes.moved.join(', '),
  ]);
}

Future<void> inventory(String root, {bool check = false}) async {
  final ui = await exportsOf(
    p.join(root, 'packages/arcane_ui/lib/arcane_ui.dart'),
  );
  File adapter(String name) =>
      File(p.join(root, 'packages', name, 'lib', '$name.dart'));
  final renderers = rendererMatrix(
    ui,
    adapter('arcane_ui_jaspr'),
    adapter('arcane_ui_flutter'),
  );
  final packages = [
    root,
    ...Directory(p.join(root, 'packages'))
        .listSync()
        .whereType<Directory>()
        .map((d) => d.path)
        .where((dir) => p.basename(dir).startsWith('arcane_jaspr_'))
        .toList()
      ..sort(),
  ];
  final rows = <String>[], browser = <String>[], comparisons = <String>[];
  final enums = <String>[];
  final remainingInputs = _inputs.keys.toSet();
  for (final dir in packages) {
    final package = dir == root ? 'arcane_jaspr' : p.basename(dir);
    final lib = p.join(dir, 'lib');
    final symbols = await exportsOf(p.join(lib, '$package.dart'));
    for (final entry in symbols.entries) {
      final e = entry.value;
      final uri = e.library?.uri.toString() ?? '';
      final name = entry.key;
      final alias = componentAlias(name, uri);
      if (alias != null &&
          (e is! TypeAliasElement ||
              e.aliasedType.element != symbols[alias] ||
              symbols[alias] is! ClassElement ||
              ui[alias] is! ClassElement)) {
        throw StateError('Review the class behind $name and $alias');
      }
      final renamedEnum = rendererEnum(name, uri);
      if (renamedEnum != null) {
        final destination = ui[renamedEnum];
        if (e is! EnumElement ||
            destination is! EnumElement ||
            e.constants.map((c) => c.name).join(',') !=
                destination.constants.map((c) => c.name).join(',')) {
          throw StateError(
            'Review enum values and ordering for $name and $renamedEnum',
          );
        }
      }
      if (e is EnumElement) {
        final destination = renamedEnum ?? name;
        enums.add(_enumRow(package, name, e, destination, ui[destination]));
      }
      final input = _input(name, uri);
      if (input != null) {
        remainingInputs.remove(name);
        if (ui[input] is! ClassElement) {
          throw StateError('Missing shared class $input for $name');
        }
      }
      final target = ui[name];
      final category = _classify(name, uri, target != null);
      void add(String symbol, Element part, bool match) {
        final migration =
            _migrationTarget(symbol, uri) ?? _migrationTarget(name, uri);
        rows.add(
          _row([
            package,
            symbol,
            part.kind.name,
            uri,
            category,
            match ? 'name match' : migration ?? 'unmapped',
            part.displayString(includePositionalParameterNames: true),
          ]),
        );
      }

      if (input == null &&
          uri.startsWith('package:arcane_jaspr/core/props/') &&
          name.endsWith('Props') &&
          e is ClassElement) {
        throw StateError('Review the new renderer input $name in $uri');
      }
      add(name, e, target != null);
      if (e is InterfaceElement) {
        for (final ctor in e.constructors.where((e) => e.isPublic)) {
          final suffix = ctor.name == 'new' ? '' : '.${ctor.name}';
          final shared = target is InterfaceElement
              ? target.constructors
                    .where((c) => c.name == ctor.name && c.isPublic)
                    .firstOrNull
              : null;
          final symbol = '$name$suffix()';
          add(symbol, ctor, shared != null);
          if (input != null) {
            final mapped = rendererWidget(symbol, uri) ?? input;
            final type = ui[mapped.split('.').first] as ClassElement;
            final member = mapped.contains('.')
                ? mapped.split('.').last
                : 'new';
            final mappedConstructor = type.constructors
                .where((c) => c.name == member && c.isPublic)
                .firstOrNull;
            if (mappedConstructor == null) {
              throw StateError(
                'Missing shared constructor $mapped for $symbol',
              );
            }
            comparisons.add(
              _comparison(package, symbol, ctor, mappedConstructor),
            );
          }
          if (shared != null) {
            comparisons.add(_comparison(package, symbol, ctor, shared));
          }
        }
      }
    }
    for (final file in dartFiles(lib)) {
      final unit = parseString(
        content: file.readAsStringSync(),
        throwIfDiagnostics: false,
      ).unit;
      for (final d in unit.directives.whereType<NamespaceDirective>()) {
        for (final uri in [d.uri, ...d.configurations.map((c) => c.uri)]) {
          final value = uri.stringValue ?? '';
          if (RegExp(
            r'^(dart:(html|js|ui_web)|package:(web|universal_web|jaspr/(client|dom)))|_web\.dart',
          ).hasMatch(value)) {
            browser.add(
              _row([
                package,
                p.relative(file.path, from: dir).split(p.separator).join('/'),
                value,
              ]),
            );
          }
        }
      }
    }
    stdout.writeln('$package  ${symbols.length} exported names');
  }
  void write(String name, String header, List<String> lines) {
    final file = File(p.join(root, 'doc/arcane_ui', name));
    final data = '$header\n${(lines..sort()).join('\n')}\n';
    if (check) {
      if (!file.existsSync() || file.readAsStringSync() != data) {
        throw StateError('Regenerate $name using arcane inventory');
      }
    } else {
      file.writeAsStringSync(data);
    }
  }

  if (remainingInputs.isNotEmpty) {
    throw StateError('Review obsolete renderer mappings for $remainingInputs');
  }
  write(
    'compatibility.csv',
    'package,symbol,kind,origin,classification,shared,signature',
    rows,
  );
  write(
    'renderers.csv',
    'shared_widget,jaspr_dispatch,flutter_dispatch',
    renderers,
  );
  write(
    'constructors.csv',
    'package,constructor,removed_arguments,newly_required,type_changes,default_changes,shared_signature',
    comparisons,
  );
  write(
    'enums.csv',
    'package,enum,shared,status,original_members,shared_members,missing,added,changed_index',
    enums,
  );
  write('browser.csv', 'package,file,dependency', browser);
}
