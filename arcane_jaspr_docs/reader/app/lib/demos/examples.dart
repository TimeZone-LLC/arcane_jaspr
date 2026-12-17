part of '../demos.dart';

// Keep examples self-contained. The reader displays the source of each function.
Widget _accordionExample() => const ArcaneAccordion(
  items: [
    ArcaneAccordionItem(
      title: 'Can I edit offline?',
      content: 'Yes. Changes sync when you reconnect.',
      defaultOpen: true,
    ),
    ArcaneAccordionItem(
      title: 'Who can see my notes?',
      content: 'Only people you invite.',
    ),
  ],
);

Widget _alertExample() => const ArcaneAlert(
  color: ColorVariant.success,
  title: 'Sync complete',
  message: 'All three notes are up to date.',
);

Widget _alertDialogExample(bool open, ValueChanged<bool> show) => Collection(
  children: [
    Button(label: 'Review conflict', onPressed: () => show(true)),
    ArcaneAlertDialog(
      isOpen: open,
      title: 'Two versions saved',
      message: 'A teammate edited this note while you were offline. Both copies are in Drafts.',
      onDismiss: () => show(false),
    ),
  ],
);

Widget _aspectRatioExample() => const ArcaneAspectRatio(
  ratio: 16 / 9,
  child: Card(child: Center(child: Text('16 × 9', heading: true))),
);

Widget _avatarExample() => const ArcaneAvatarGroup(
  avatars: [
    ArcaneAvatar(initials: 'JL', label: 'Jules Lee'),
    ArcaneAvatar(initials: 'ME', label: 'Mina Ellis'),
    ArcaneAvatar(initials: 'RT', label: 'Ravi Tran'),
  ],
);

Widget _badgeExample() => const Wrap(
  spacing: 8,
  runSpacing: 8,
  children: [
    ArcaneStatusBadge.success('Published'),
    ArcaneStatusBadge.warning('In review'),
    ArcaneStatusBadge(label: 'Draft', status: StatusType.offline),
  ],
);

Widget _breadcrumbExample(int depth, ValueChanged<int> go) {
  const pages = ['Home', 'Notes', 'Field'];
  return Collection(
    children: [
      ArcaneBreadcrumbs(
        items: [
          for (final name in pages.take(depth + 1)) BreadcrumbItem(label: name),
        ],
        onItemClick: (_, index) => go(index),
      ),
      if (depth < 2)
        Button.outline(
          label: 'Open ${pages[depth + 1]}',
          onPressed: () => go(depth + 1),
        ),
    ],
  );
}

Widget _buttonExample(
  ({int count, String result}) state,
  ValueChanged<({int count, String result})> update,
) => Column(
  mainAxisSize: MainAxisSize.min,
  spacing: 8,
  children: [
    Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        Button.primary(
          label: 'Clicked ${state.count}',
          onPressed: () => update((count: state.count + 1, result: '')),
        ),
        Button.secondary(
          label: 'Secondary',
          onPressed: () =>
              update((count: state.count, result: 'Secondary selected.')),
        ),
        Button.outline(
          label: 'Outline',
          onPressed: () =>
              update((count: state.count, result: 'Outline selected.')),
        ),
      ],
    ),
    if (state.result.isNotEmpty) Text(state.result),
  ],
);

Widget _buttonGroupExample(String action, ValueChanged<String> select) {
  final actions = [
    Button.secondary(label: 'Back', onPressed: () => select('Back')),
    Button.primary(label: 'Continue', onPressed: () => select('Continue')),
  ];
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('Button group'),
      ButtonGroup(children: actions),
      const Gutter.medium(),
      const Text('Toolbar'),
      ArcaneToolbar(children: actions),
      const Gutter.medium(),
      const Text('Button panel'),
      ButtonPanel(children: actions),
      Text(action),
    ],
  );
}

Widget _calendarExample(DateTime day, ValueChanged<DateTime> select) =>
    ArcaneCalendar(selected: day, onSelect: select);

Widget _cardExample() => const Card(
  child: Collection(
    gap: 6,
    children: [
      Text('Field notes', heading: true),
      Text('An annotated survey of the north coast.'),
      Text('12 entries · 4 contributors', muted: true),
    ],
  ),
);

Widget _carouselExample() => CardCarousel(
  children: [
    for (final place in ['Nairobi', 'Kyoto', 'Lisbon'])
      Card(child: Text(place, heading: true)),
  ],
);

Widget _chartExample() => const ArcaneChart(
  title: 'Revenue',
  points: [
    ArcaneChartPoint(label: 'Jan', value: 12),
    ArcaneChartPoint(label: 'Feb', value: 18),
    ArcaneChartPoint(label: 'Mar', value: 16),
    ArcaneChartPoint(label: 'Apr', value: 24),
  ],
);

Widget _checkboxExample(
  Set<ComponentSize> selected,
  ValueChanged<Set<ComponentSize>> change,
) {
  void toggle(ComponentSize size, bool enabled) {
    final next = {...selected};
    if (enabled) {
      next.add(size);
    } else {
      next.remove(size);
    }
    change(next);
  }

  return Container(
    constraints: const BoxConstraints(maxWidth: 420),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ArcaneCheckbox(
          checked: selected.contains(ComponentSize.sm),
          size: ComponentSize.sm,
          label: 'Compact control',
          onChanged: (v) => toggle(ComponentSize.sm, v),
        ),
        ArcaneCheckbox(
          checked: selected.contains(ComponentSize.md),
          label: 'Enable notifications',
          description: 'Receive updates when a background task completes.',
          onChanged: (v) => toggle(ComponentSize.md, v),
        ),
        ArcaneCheckbox(
          checked: selected.contains(ComponentSize.lg),
          size: ComponentSize.lg,
          label: 'Include detailed activity in the weekly report',
          onChanged: (v) => toggle(ComponentSize.lg, v),
        ),
        const ArcaneCheckbox(
          checked: false,
          label: 'Unavailable option',
          disabled: true,
        ),
        const ArcaneCheckbox(
          checked: true,
          label: 'Required option',
          disabled: true,
        ),
      ],
    ),
  );
}

Widget _collapsibleExample() => const ArcaneDisclosure(
  summary: Text('File details'),
  child: Text('Markdown · 14 KB'),
);

Widget _comboboxExample(String? city, ValueChanged<String?> select) =>
    ArcaneCombobox<String>(
      label: 'City',
      placeholder: 'Choose a city',
      searchPlaceholder: 'Find a city',
      value: city,
      clearable: true,
      options: [
        for (final name in ['Athens', 'Kyoto', 'Lima', 'Lisbon'])
          ComboboxOption(value: name, label: name),
      ],
      onChanged: select,
    );

Widget _commandExample(
  ({bool open, String choice}) state,
  ValueChanged<({bool open, String choice})> change,
) => Collection(
  children: [
    Button(
      label: 'Go to…',
      onPressed: () => change((open: true, choice: state.choice)),
    ),
    Text('Folder · ${state.choice}'),
    ArcaneCommand.controlled(
      onSelectItem: (item) => item.onSelect?.call(),
      isOpen: state.open,
      title: 'Open folder',
      compact: true,
      onClose: () => change((open: false, choice: state.choice)),
      groups: [
        CommandGroup(
          items: [
            for (final name in ['Inbox', 'Drafts', 'Archive'])
              CommandItem(
                label: name,
                onSelect: () => change((open: false, choice: name)),
              ),
          ],
        ),
      ],
    ),
  ],
);

Widget _contextMenuExample(String status, ValueChanged<String> change) =>
    ArcaneContextMenu(
      trigger: Button.outline(label: 'Note · $status'),
      items: [
        MenuItemAction(label: 'Publish', onSelect: () => change('Published')),
        MenuItemAction(
          label: 'Move to drafts',
          onSelect: () => change('Draft'),
        ),
      ],
    );

Widget _dataTableExample() => Container(
  constraints: const BoxConstraints(minHeight: 220),
  child: DataTable<({String name, String role, String status})>(
    label: 'Users',
    items: const [
      (name: 'Alex', role: 'Admin', status: 'Active'),
      (name: 'Sam', role: 'Editor', status: 'Pending'),
      (name: 'Rae', role: 'Viewer', status: 'Active'),
    ],
    columns: [
      DataColumn(header: 'Name', builder: (user) => Text(user.name)),
      DataColumn(header: 'Role', builder: (user) => Text(user.role)),
      DataColumn(header: 'Status', builder: (user) => Text(user.status)),
    ],
  ),
);

Widget _datePickerExample(DateTime? date, ValueChanged<DateTime?> select) =>
    Container(
      constraints: const BoxConstraints(maxWidth: 320),
      child: ArcaneDatePicker(
        label: 'Start date',
        value: date,
        onChanged: select,
      ),
    );

Widget _dialogExample(bool open, ValueChanged<bool> show) => Collection(
  children: [
    Button(label: 'View details', onPressed: () => show(true)),
    ArcaneDialog(
      isOpen: open,
      title: 'North coast',
      child: const Text('12 notes by Jules Lee and three contributors.'),
      onClose: () => show(false),
    ),
  ],
);

Widget _directionExample(bool rtl, ValueChanged<bool> change) => Collection(
  children: [
    ArcaneToggleSwitch(label: 'Right to left', value: rtl, onChanged: change),
    ArcaneDirection(
      value: rtl ? ArcaneDirectionValue.rtl : ArcaneDirectionValue.ltr,
      children: const [
        Wrap(spacing: 12, children: [Text('1'), Text('2'), Text('3')]),
      ],
    ),
  ],
);

Widget _drawerExample(bool open, ValueChanged<bool> show) => Collection(
  children: [
    Button(label: 'Show outline', onPressed: () => show(true)),
    ArcaneDrawer(
      isOpen: open,
      header: const Text('Outline', heading: true),
      child: const Collection(
        children: [Text('Arrival'), Text('Local walks'), Text('Food')],
      ),
      onClose: () => show(false),
    ),
  ],
);

Widget _dropdownMenuExample(
  ({String action, bool status, bool details, String density}) state,
  ValueChanged<({String action, bool status, bool details, String density})>
  update,
) {
  void change({String? action, bool? status, bool? details, String? density}) {
    update((
      action: action ?? state.action,
      status: status ?? state.status,
      details: details ?? state.details,
      density: density ?? state.density,
    ));
  }

  return Container(
    constraints: const BoxConstraints(maxWidth: 420),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        ArcaneDropdownMenu(
          trigger: const Button.secondary(label: 'Open menu'),
          items: [
            MenuItemAction(
              label: 'Profile',
              onSelect: () => change(action: 'Profile selected'),
            ),
            MenuItemAction(
              label: 'Billing',
              onSelect: () => change(action: 'Billing selected'),
            ),
            const MenuItemSeparator(),
            MenuItemCheckbox(
              label: 'Show status',
              checked: state.status,
              onChanged: (value) => change(status: value),
            ),
            MenuItemCheckbox(
              label: 'Show details',
              checked: state.details,
              onChanged: (value) => change(details: value),
            ),
            const MenuItemCheckbox(
              label: 'Required setting',
              checked: true,
              disabled: true,
            ),
            const MenuItemSeparator(),
            for (final density in ['Comfortable', 'Compact'])
              MenuItemRadio(
                label: density,
                group: 'demo-menu-density',
                value: density,
                selected: density == state.density,
                onChanged: (value) => change(density: value),
              ),
            const MenuItemSeparator(),
            MenuItemAction(
              label: 'Sign out',
              destructive: true,
              onSelect: () => change(action: 'Sign out selected'),
            ),
          ],
        ),
        Text(state.action),
      ],
    ),
  );
}

Widget _emptyExample(bool created, ValueChanged<bool> create) => created
    ? Button.outline(label: 'Remove note', onPressed: () => create(false))
    : ArcaneEmptyState(
        title: 'No notes yet',
        description: 'Save your first idea here.',
        action: Button(label: 'New note', onPressed: () => create(true)),
      );

Widget _fieldExample(String email, ValueChanged<String> setEmail) {
  final invalid = email.isNotEmpty && !email.contains('@');
  return ArcaneFieldGroup(
    children: [
      ArcaneFormField(
        controlId: 'demo-field-email',
        orientation: FieldOrientation.responsive,
        invalid: invalid,
        children: [
          const ArcaneFieldLabel('Email'),
          ArcaneFieldContent(
            children: [
              TextInput(
                id: 'demo-field-email',
                placeholder: 'name@company.com',
                value: email,
                fullWidth: true,
                onChanged: setEmail,
              ),
              const ArcaneFieldDescription(
                'We only use this for account notices.',
              ),
              if (invalid)
                const ArcaneFieldError('Enter an address with an @.'),
            ],
          ),
        ],
      ),
    ],
  );
}

Widget _hoverCardExample() => const ArcaneHoverCard(
  trigger: Button.outline(label: '@jules'),
  content: Text('Jules Lee · Editor'),
  maxWidth: 190,
);

Widget _inputExample(String text, ValueChanged<String> change) => TextInput(
  label: 'Note title',
  placeholder: 'North coast',
  fullWidth: true,
  value: text,
  onChanged: change,
);

Widget _inputGroupExample(
  ({String first, String last}) name,
  ValueChanged<({String first, String last})> change,
) => ArcaneInputGroup(
  children: [
    TextInput(
      label: 'First name',
      value: name.first,
      fullWidth: true,
      onChanged: (first) => change((first: first, last: name.last)),
    ),
    TextInput(
      label: 'Last name',
      value: name.last,
      fullWidth: true,
      onChanged: (last) => change((first: name.first, last: last)),
    ),
  ],
);

Widget _inputOtpExample(String digits, ValueChanged<String> change) =>
    ArcaneOtpInput(
      label: 'Four-digit code',
      size: OtpInputSize.sm,
      length: 4,
      value: digits,
      onChanged: change,
    );

Widget _itemExample(bool saved, ValueChanged<bool> change) => ArcaneItem(
  child: ArcaneCheckbox(
    label: 'Read introduction',
    checked: saved,
    onChanged: change,
  ),
);

Widget _kbdExample() => const Wrap(
  spacing: 8,
  runSpacing: 8,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [ArcaneKbd('Ctrl'), ArcaneKbd('K'), Text('Search')],
);

Widget _menubarExample(String status, ValueChanged<String> change) =>
    Collection(
      children: [
        ArcaneMenubar(
          menus: [
            ArcaneMenubarMenu(
              label: 'File',
              items: [
                MenuItemAction(
                  label: 'New note',
                  onSelect: () => change('Draft'),
                ),
                MenuItemAction(label: 'Save', onSelect: () => change('Saved')),
              ],
            ),
            ArcaneMenubarMenu(
              label: 'Share',
              items: [
                MenuItemAction(
                  label: 'Publish',
                  onSelect: () => change('Published'),
                ),
                MenuItemAction(
                  label: 'Make private',
                  onSelect: () => change('Private'),
                ),
              ],
            ),
          ],
        ),
        Text('Note · $status'),
      ],
    );

Widget _navigationMenuExample(String page, ValueChanged<String> go) =>
    ArcaneNavDropdown(
      label: page,
      width: 190,
      onNavigate: (uri) => go(uri.pathSegments.last),
      content: Collection(
        children: [
          for (final name in ['Overview', 'Map', 'Gallery'])
            ArcaneSidebarItem(
              label: name,
              selected: name == page,
              href: '/$name',
            ),
        ],
      ),
    );

Widget _paginationExample(int page, ValueChanged<int> turn) => ArcanePagination(
  currentPage: page,
  totalPages: 3,
  showFirstLast: false,
  showPrevNext: false,
  onPageChange: turn,
);

Widget _popoverExample() => const ArcanePopover(
  trigger: Button.outline(label: 'Reading time'),
  content: Text('6 minutes · 1,200 words'),
);

Widget _progressExample(int count, ValueChanged<int> change) => Collection(
  children: [
    ArcaneProgressBar(
      value: count / 5,
      label: 'Notes reviewed',
      showValue: true,
    ),
    Button.outline(
      label: count == 5 ? 'Start over' : 'Review next',
      onPressed: () => change(count == 5 ? 0 : count + 1),
    ),
  ],
);

Widget _radioGroupExample(String plan, ValueChanged<String> change) =>
    ArcaneRadioGroup<String>(
      value: plan,
      options: const [
        RadioOption(
          value: 'starter',
          label: 'Starter',
          description: 'One workspace for a small project.',
        ),
        RadioOption(
          value: 'pro',
          label: 'Pro',
          description: 'Shared workspaces and scheduled reports for your team.',
        ),
        RadioOption(value: 'enterprise', label: 'Enterprise', disabled: true),
      ],
      onChanged: change,
    );

Widget _resizableExample() => const ArcaneResizable(
  height: 125,
  panels: [
    ResizablePanelData(
      child: Center(child: Text('Notes')),
      defaultSize: 50,
      minSize: 30,
    ),
    ResizablePanelData(
      child: Center(child: Text('Map')),
      defaultSize: 50,
      minSize: 30,
    ),
  ],
);

Widget _scrollAreaExample() => ArcaneScrollArea(
  height: 132,
  label: 'Travel journal',
  child: Collection(
    children: [
      for (final city in [
        'Oslo',
        'Berlin',
        'Vienna',
        'Venice',
        'Rome',
        'Naples',
        'Palermo',
      ])
        Text(city),
    ],
  ),
);

Widget _selectExample(String language, ValueChanged<String> change) =>
    ArcaneSelect.strings(
      label: 'Language',
      options: const ['English', 'Italiano', 'Português'],
      value: language,
      onChanged: change,
    );

Widget _separatorExample() => const Collection(
  children: [
    Text('North coast', heading: true),
    ArcaneSeparator(decorative: false),
    Text('12 notes · Updated today', muted: true),
  ],
);

Widget _sheetExample(bool open, ValueChanged<bool> show) => Collection(
  children: [
    Button(label: 'Show authors', onPressed: () => show(true)),
    ArcaneSheet(
      isOpen: open,
      title: 'Authors',
      onClose: () => show(false),
      child: const Collection(
        children: [Text('Jules Lee'), Text('Mina Ellis')],
      ),
    ),
  ],
);

Widget _sidebarExample(String page, ValueChanged<String> go) => ArcaneSidebar(
  width: 220,
  showCollapseToggle: false,
  children: [
    for (final name in ['Notes', 'Bookmarks', 'Archive'])
      ArcaneSidebarItem(
        label: name,
        selected: page == name,
        onTap: () => go(name),
      ),
  ],
);

Widget _skeletonExample(bool loading, ValueChanged<bool> change) => Collection(
  children: [
    if (loading) ...[
      const ArcaneSkeleton(height: 20, widthFactor: 0.55),
      const ArcaneSkeleton(height: 16, widthFactor: 0.85),
    ] else ...[
      const Text('North coast', heading: true),
      const Text('12 notes · 4 contributors'),
    ],
    Button.outline(
      label: loading ? 'Show note' : 'Show placeholder',
      onPressed: () => change(!loading),
    ),
  ],
);

Widget _sliderExample(double zoom, ValueChanged<double> change) => ArcaneSlider(
  label: 'Zoom',
  min: 25,
  max: 200,
  step: 5,
  valueSuffix: '%',
  value: zoom,
  onChanged: change,
);

Widget _sonnerExample(ToastManager manager) => Collection(
  children: [
    Button(label: 'Save note', onPressed: () => manager.success('Note saved')),
    ArcaneSonner(manager: manager),
  ],
);

Widget _spinnerExample() => const ArcaneSpinner(label: 'Syncing notes');

Widget _switchExample(
  Set<ComponentSize> selected,
  ValueChanged<Set<ComponentSize>> change,
) {
  void toggle(ComponentSize size, bool enabled) {
    final next = {...selected};
    if (enabled) {
      next.add(size);
    } else {
      next.remove(size);
    }
    change(next);
  }

  return Container(
    constraints: const BoxConstraints(maxWidth: 420),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ArcaneToggleSwitch(
          value: selected.contains(ComponentSize.sm),
          size: ComponentSize.sm,
          label: 'Compact control',
          onChanged: (v) => toggle(ComponentSize.sm, v),
        ),
        ArcaneToggleSwitch(
          value: selected.contains(ComponentSize.md),
          label: 'Enable sync',
          onChanged: (v) => toggle(ComponentSize.md, v),
        ),
        ArcaneToggleSwitch(
          value: selected.contains(ComponentSize.lg),
          size: ComponentSize.lg,
          label: 'Automatically synchronize changes across workspaces',
          onChanged: (v) => toggle(ComponentSize.lg, v),
        ),
        const ArcaneToggleSwitch(
          value: false,
          label: 'Unavailable option',
          disabled: true,
        ),
        const ArcaneToggleSwitch(
          value: true,
          label: 'Required option',
          disabled: true,
        ),
      ],
    ),
  );
}

Widget _tableExample() => const StaticTable(
  label: 'Trip schedule',
  headers: ['City', 'Days'],
  rows: [
    [Text('Athens'), Text('3')],
    [Text('Kyoto'), Text('4')],
    [Text('Lisbon'), Text('3')],
  ],
);

Widget _tabsExample() => const ArcaneTabs(
  label: 'Travel notes',
  tabs: [
    ArcaneTabItem(label: 'Drafts', content: Text('A walk in Lisbon')),
    ArcaneTabItem(label: 'Published', content: Text('Cycling in Kyoto')),
  ],
);

Widget _textareaExample(String note, ValueChanged<String> change) => TextArea(
  rows: 3,
  label: 'Trip notes',
  placeholder: 'What did you see?',
  value: note,
  onChanged: change,
);

Widget _toggleExample(bool pinned, ValueChanged<bool> change) =>
    ArcaneToggleButton(label: 'Pin note', value: pinned, onChanged: change);

Widget _toggleGroupExample(String? view, ValueChanged<String?> change) =>
    ArcaneToggleGroup(
      ariaLabel: 'View',
      value: view,
      onChanged: change,
      items: const [
        ToggleGroupItem(value: 'List', child: Text('List')),
        ToggleGroupItem(value: 'Grid', child: Text('Grid')),
      ],
    );

Widget _tooltipExample(bool saved, ValueChanged<bool> save) => ArcaneTooltip(
  text: saved ? 'Remove bookmark' : 'Bookmark this note',
  child: Button.outline(
    label: saved ? 'Saved' : 'Save',
    onPressed: () => save(!saved),
  ),
);

Widget _typographyExample() => const Collection(
  gap: 8,
  children: [
    Text('North coast', heading: true, role: TextRole.title),
    Text('A footpath leads down to the old pier.'),
    Text('Jules Lee · 6 min read', muted: true),
  ],
);

Widget _aliasesExample(String result, ValueChanged<String> change) => ArcaneBox(
  maxWidth: 460,
  padding: PaddingPreset.lg,
  background: Background.backgroundSecondary,
  border: BorderPreset.subtle,
  borderRadius: Radius.md,
  child: Collection(
    gap: 8,
    children: [
      const Text.heading3('Widget aliases'),
      const Text.body('Compose layout with the same surface primitives.'),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Button.primary(
            label: 'Save',
            onPressed: () => change('Save selected.'),
          ),
          Button.secondary(
            label: 'Cancel',
            onPressed: () => change('Cancel selected.'),
          ),
        ],
      ),
      if (result.isNotEmpty) Text(result),
    ],
  ),
);

Widget _bordersExample() {
  Widget tile(
    String label,
    BorderPreset border,
    Radius radius,
    Shadow shadow,
  ) => ArcaneBox(
    width: 120,
    padding: PaddingPreset.lg,
    background: Background.surface,
    border: border,
    borderRadius: radius,
    shadow: shadow,
    child: Text.body(label, textAlign: TextAlign.center),
  );
  return Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      tile('Subtle', BorderPreset.subtle, Radius.sm, Shadow.none),
      tile('Accent', BorderPreset.accentThick, Radius.md, Shadow.sm),
      tile('Dashed', BorderPreset.dashedStandard, Radius.none, Shadow.none),
    ],
  );
}

Widget _colorsExample() {
  Widget tile(String label, Background background, TextColor color) =>
      ArcaneBox(
        width: 120,
        padding: PaddingPreset.lg,
        background: background,
        border: BorderPreset.standard,
        borderRadius: Radius.md,
        child: Text.body(label, color: color, textAlign: TextAlign.center),
      );
  return Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      tile('Surface', Background.surface, TextColor.primary),
      tile('Primary', Background.primary, TextColor.onPrimary),
      tile('Info', Background.info, TextColor.infoForeground),
    ],
  );
}

Widget _displayExample() => const ArcaneBox(
  maxWidth: 520,
  padding: PaddingPreset.lg,
  background: Background.surface,
  border: BorderPreset.standard,
  borderRadius: Radius.md,
  child: Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      ArcaneStatusBadge.secondary('Wrap'),
      ArcaneStatusBadge.secondary('Align'),
      ArcaneStatusBadge.secondary('Justify'),
      ArcaneStatusBadge.secondary('Gap'),
    ],
  ),
);

Widget _effectsExample(bool elevated, ValueChanged<bool> change) => ArcaneBox(
  maxWidth: 460,
  padding: PaddingPreset.lg,
  background: Background.surface,
  border: BorderPreset.standard,
  borderRadius: Radius.md,
  shadow: elevated ? Shadow.lg : Shadow.md,
  children: [
    const Text.heading3('Theme effects'),
    const Text.body('Effects remain tied to the active stylesheet.'),
    Button.secondary(
      label: elevated ? 'Reduce elevation' : 'Increase elevation',
      onPressed: () => change(!elevated),
    ),
  ],
);

Widget _spacingExample(String result, ValueChanged<String> change) => ArcaneBox(
  maxWidth: 420,
  padding: PaddingPreset.lg,
  background: Background.surface,
  border: BorderPreset.standard,
  borderRadius: Radius.md,
  child: Collection(
    gap: Gap.md.value,
    children: [
      Button.primary(
        label: 'First action',
        onPressed: () => change('First action selected.'),
      ),
      Button.secondary(
        label: 'Second action',
        onPressed: () => change('Second action selected.'),
      ),
      Button.ghost(
        label: 'Quiet action',
        onPressed: () => change('Quiet action selected.'),
      ),
      if (result.isNotEmpty) Text(result),
    ],
  ),
);

Widget _stylingExample(
  ({bool elevated, String result}) state,
  ValueChanged<({bool elevated, String result})> change,
) => ArcaneBox(
  maxWidth: 520,
  padding: PaddingPreset.lg,
  background: Background.surface,
  border: BorderPreset.standard,
  borderRadius: Radius.md,
  shadow: state.elevated ? Shadow.md : Shadow.none,
  children: [
    const ArcaneStatusBadge.info('Live stylesheet'),
    const Text.heading3('Renderer-owned styling'),
    const Text.body(
      'Swap stylesheet, palette, or theme without changing this widget.',
    ),
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Button.primary(
          label: 'Primary action',
          onPressed: () => change((
            elevated: state.elevated,
            result: 'Primary action selected.',
          )),
        ),
        Button.secondary(
          label: state.elevated ? 'Flatten' : 'Raise',
          onPressed: () =>
              change((elevated: !state.elevated, result: state.result)),
        ),
      ],
    ),
    if (state.result.isNotEmpty) Text(state.result),
  ],
);

Widget _themingExample(String result, ValueChanged<String> change) => ArcaneBox(
  maxWidth: 500,
  padding: PaddingPreset.lg,
  background: Background.card,
  border: BorderPreset.accent,
  borderRadius: Radius.md,
  shadow: Shadow.sm,
  children: [
    const Text.heading3('Theme-owned controls'),
    const Text.body(
      'Buttons, badges, and surfaces inherit the active renderer.',
    ),
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Button.primary(
          label: 'Primary',
          onPressed: () => change('Primary selected.'),
        ),
        Button.secondary(
          label: 'Secondary',
          onPressed: () => change('Secondary selected.'),
        ),
      ],
    ),
    if (result.isNotEmpty) Text(result),
  ],
);

Widget _tokensExample(String result, ValueChanged<String> change) => ArcaneBox(
  maxWidth: 520,
  padding: PaddingPreset.lg,
  background: Background.surface,
  border: BorderPreset.standard,
  borderRadius: Radius.md,
  children: [
    const Text.heading3('Token-driven surface'),
    const Text.body(
      'The same tokens resolve through the active stylesheet and palette.',
    ),
    const Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        ArcaneStatusBadge.primary('Primary'),
        ArcaneStatusBadge.success('Success'),
        ArcaneStatusBadge.warning('Warning'),
      ],
    ),
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Button.primary(
          label: 'Confirm',
          onPressed: () => change('Confirm selected.'),
        ),
        Button.secondary(
          label: 'Cancel',
          onPressed: () => change('Cancel selected.'),
        ),
      ],
    ),
    if (result.isNotEmpty) Text(result),
  ],
);

Widget _typographyStylesExample() => const ArcaneBox(
  maxWidth: 500,
  padding: PaddingPreset.lg,
  background: Background.surface,
  border: BorderPreset.standard,
  borderRadius: Radius.md,
  child: Collection(
    gap: 8,
    children: [
      Text.heading2('Heading'),
      Text.subheading('Subheading'),
      Text.body('Body copy adapts per stylesheet without page-specific CSS.'),
      Text.bodySmall('Small copy and captions keep their hierarchy.'),
    ],
  ),
);
