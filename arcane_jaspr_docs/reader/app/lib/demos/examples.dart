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

Widget _buttonGroupExample(int page, ValueChanged<int> turn) => ButtonGroup(
  children: [
    Button.outline(
      label: 'Back',
      disabled: page == 1,
      onPressed: () => turn(page - 1),
    ),
    Text('$page / 5'),
    Button(label: 'Next', disabled: page == 5, onPressed: () => turn(page + 1)),
  ],
);

Widget _calendarExample(DateTime? day, ValueChanged<DateTime?> select) =>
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
  title: 'Notes per day',
  points: [
    ArcaneChartPoint(label: 'Mon', value: 3),
    ArcaneChartPoint(label: 'Tue', value: 7),
    ArcaneChartPoint(label: 'Wed', value: 5),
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

Widget _dataTableExample() => DataTable<String>(
  label: 'City guides',
  items: const ['Kyoto', 'Athens', 'Lisbon'],
  columns: [
    DataColumn(
      header: 'City',
      sortable: true,
      compare: (a, b) => a.compareTo(b),
      builder: (city) => Text(city),
    ),
    DataColumn(
      header: 'Days',
      builder: (city) => Text(city == 'Kyoto' ? '4' : '3'),
    ),
  ],
);

Widget _datePickerExample(DateTime? date, ValueChanged<DateTime?> select) =>
    ArcaneDatePicker(label: 'Publish date', value: date, onChanged: select);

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

Widget _dropdownMenuExample(String role, ValueChanged<String> select) =>
    ArcaneDropdownMenu(
      trigger: Button.outline(label: role, icon: ArcaneIcon.chevronDown()),
      items: [
        for (final name in ['Reader', 'Editor', 'Owner'])
          MenuItemAction(label: name, onSelect: () => select(name)),
      ],
    );

Widget _emptyExample(bool created, ValueChanged<bool> create) => created
    ? Button.outline(label: 'Remove note', onPressed: () => create(false))
    : ArcaneEmptyState(
        title: 'No notes yet',
        description: 'Save your first idea here.',
        action: Button(label: 'New note', onPressed: () => create(true)),
      );

Widget _fieldExample(String name, ValueChanged<String> change) =>
    ArcaneFormField(
      controlId: 'pen-name',
      children: [
        const ArcaneFieldLabel('Pen name'),
        TextInput(
          id: 'pen-name',
          value: name,
          onChanged: change,
          fullWidth: true,
        ),
        const ArcaneFieldDescription('Shown below your article.'),
      ],
    );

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
