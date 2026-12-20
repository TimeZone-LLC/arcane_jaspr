part of '../demos.dart';

// Keep examples self-contained. The reader displays the source of each function.
Widget _accordionExample() => const ArcaneAccordion(
  items: [
    ArcaneAccordionItem(
      title: 'What is Arcane Jaspr?',
      content: 'A Flutter-like DX for Jaspr with semantic HTML output.',
      defaultOpen: true,
    ),
    ArcaneAccordionItem(
      title: 'Can I swap themes quickly?',
      content: 'Yes. Switch between Shadcn and Neon with one stylesheet.',
    ),
  ],
);

Widget _alertExample() => const Collection(
  children: [
    ArcaneAlert.info(
      title: 'Heads up',
      message: 'This is a live alert preview rendered by the current theme.',
    ),
    ArcaneAlert.success(
      title: 'Published',
      message: 'Accent alerts use a complete, uniform perimeter.',
      variant: AlertStyle.accent,
    ),
  ],
);

Widget _alertDialogExample(
  ({bool alert, bool confirm, String result}) state,
  ValueChanged<({bool alert, bool confirm, String result})> update,
) {
  void show({bool alert = false, bool confirm = false, String? result}) =>
      update((alert: alert, confirm: confirm, result: result ?? state.result));

  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          Button.secondary(
            label: 'Show alert',
            onPressed: () => show(alert: true),
          ),
          Button.primary(
            label: 'Confirm action',
            onPressed: () => show(confirm: true),
          ),
        ],
      ),
      Text(state.result),
      if (state.alert)
        ArcaneAlertDialog(
          title: 'Preview notification',
          message: 'This alert has one dismissal action.',
          buttonText: 'Understood',
          onDismiss: show,
        ),
      if (state.confirm)
        ArcaneConfirmDialog(
          title: 'Save example?',
          message: 'Confirm or cancel this demonstration action.',
          confirmText: 'Save example',
          onConfirm: () => show(result: 'Example saved.'),
          onCancel: () => show(result: 'Action cancelled.'),
        ),
    ],
  );
}

Widget _aspectRatioExample() => const ArcaneAspectRatio.video(
  child: Card(fillWidth: true, child: Center(child: Text('16:9 container'))),
);

Widget _avatarExample() => const ArcaneAvatarGroup.toRight(
  avatars: [
    ArcaneAvatar(initials: 'AB'),
    ArcaneAvatar(initials: 'CD'),
    ArcaneAvatar(initials: 'EF'),
  ],
);

Widget _badgeExample() => const Wrap(
  spacing: 8,
  runSpacing: 8,
  alignment: WrapAlignment.center,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [
    ArcaneStatusBadge.success('Online'),
    ArcaneStatusBadge.warning('Review'),
    ArcaneStatusBadge.info('Beta'),
  ],
);

Widget _breadcrumbExample(ValueChanged<Uri>? onNavigate) => ArcaneBreadcrumbs(
  items: const [
    BreadcrumbItem(label: 'Docs', href: '#/jaspr/docs'),
    BreadcrumbItem(
      label: 'Components',
      href: '#/jaspr/docs/components-catalog',
    ),
    BreadcrumbItem(label: 'Button'),
  ],
  separator: BreadcrumbSeparator.chevron,
  onNavigate: onNavigate,
);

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
      crossAxisAlignment: WrapCrossAlignment.center,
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

Widget _cardExample() => const Card.elevated(
  children: [
    Text.heading3('Project Card'),
    Text.body('Cards group related content with theme-owned surfaces.'),
  ],
);

Widget _carouselExample() => const CardCarousel(
  gap: 12,
  children: [
    Card(child: Text('Slide 1')),
    Card(child: Text('Slide 2')),
    Card(child: Text('Slide 3')),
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
  summary: Text('Toggle content'),
  child: Text('This disclosure is rendered by the active theme.'),
  open: true,
);

Widget _comboboxExample(String framework, ValueChanged<String> select) =>
    ArcaneCombobox<String>(
      value: framework,
      options: const [
        ComboboxOption(value: 'jaspr', label: 'Jaspr'),
        ComboboxOption(value: 'flutter', label: 'Flutter'),
        ComboboxOption(value: 'react', label: 'React'),
      ],
      onChanged: (value) {
        if (value != null) select(value);
      },
      label: 'Framework',
    );

Widget _commandExample(bool open, ValueChanged<bool> show) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    Button.secondary(label: 'Open command', onPressed: () => show(true)),
    ArcaneCommand(
      isOpen: open,
      onClose: () => show(false),
      groups: [
        CommandGroup(
          heading: 'Navigation',
          items: [
            CommandItem(label: 'Go to Dashboard', onSelect: () => show(false)),
            CommandItem(
              label: 'Open Settings',
              shortcut: 'Cmd+,',
              onSelect: () => show(false),
            ),
          ],
        ),
      ],
    ),
  ],
);

Widget _contextMenuExample(
  ({String action, bool pinned, bool details}) state,
  ValueChanged<({String action, bool pinned, bool details})> update,
) {
  void change({String? action, bool? pinned, bool? details}) => update((
    action: action ?? state.action,
    pinned: pinned ?? state.pinned,
    details: details ?? state.details,
  ));

  return Container(
    constraints: const BoxConstraints(maxWidth: 420),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ArcaneContextMenu(
          trigger: Button.secondary(
            label: 'Right-click me',
            fullWidth: true,
            onPressed: () {},
          ),
          items: [
            MenuItemAction(
              label: 'Copy',
              onSelect: () => change(action: 'Copy selected'),
            ),
            MenuItemAction(
              label: 'Rename',
              onSelect: () => change(action: 'Rename selected'),
            ),
            const MenuItemSeparator(),
            MenuItemCheckbox(
              label: 'Pinned',
              checked: state.pinned,
              onChanged: (value) => change(pinned: value),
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
          ],
        ),
        Text(state.action),
      ],
    ),
  );
}

Widget _dataTableExample() =>
    DataTable<({String name, String role, String status})>(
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
  gap: 0,
  fillWidth: false,
  children: [
    Button.primary(label: 'Open dialog', onPressed: () => show(true)),
    ArcaneDialog(
      isOpen: open,
      title: 'Confirm Settings',
      onClose: () => show(false),
      child: const Text('Apply changes to your current workspace?'),
      actions: [
        Button.secondary(label: 'Cancel', onPressed: () => show(false)),
        Button.primary(label: 'Apply', onPressed: () => show(false)),
      ],
    ),
  ],
);

Widget _directionExample() => const ArcaneDirection(
  value: ArcaneDirectionValue.rtl,
  children: [Text('Right-to-left direction preview')],
);

Widget _drawerExample(bool open, ValueChanged<bool> show) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    Button.secondary(label: 'Open drawer', onPressed: () => show(true)),
    ArcaneDrawer.left(
      isOpen: open,
      onClose: () => show(false),
      header: const Text('Navigation'),
      child: const Text('Drawer content'),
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
    ? ArcaneBox(
        maxWidth: 420,
        child: Collection(
          gap: 8,
          children: [
            const Text('Item created.'),
            Button.secondary(
              label: 'Remove item',
              onPressed: () => create(false),
            ),
          ],
        ),
      )
    : ArcaneEmptyState.noResults(
        action: Button.primary(
          label: 'Create item',
          onPressed: () => create(true),
        ),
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

Widget _hoverCardExample() => ArcaneHoverCard.hovercard(
  trigger: Button.secondary(label: 'Hover card', onPressed: () {}),
  content: const Text('A lightweight profile or preview.'),
);

Widget _inputExample(String email, ValueChanged<String> change) => TextInput(
  label: 'Email',
  placeholder: 'name@example.com',
  value: email,
  onChanged: change,
);

Widget _inputGroupExample(
  ({String search, String result}) state,
  ValueChanged<({String search, String result})> change,
  Iterable<String> components,
) {
  final query = state.search.trim().toLowerCase();
  void search() {
    final matches = components.where((key) => key.contains(query)).toList();
    final result = matches.isEmpty
        ? 'No matching components. Try “button”.'
        : '${matches.length} found · ${matches.take(4).join(', ')}${matches.length > 4 ? '…' : ''}';
    change((search: state.search, result: result));
  }

  return Collection(
    gap: 8,
    children: [
      ArcaneInputGroup(
        children: [
          TextInput(
            placeholder: 'Search',
            value: state.search,
            fullWidth: true,
            onChanged: (value) => change((search: value, result: state.result)),
            onSubmitted: query.isEmpty ? null : (_) => search(),
          ),
          Button.primary(
            label: 'Go',
            disabled: query.isEmpty,
            onPressed: search,
          ),
        ],
      ),
      if (state.result.isNotEmpty) Text(state.result),
    ],
  );
}

Widget _inputOtpExample(
  List<String> digits,
  ValueChanged<List<String>> change,
) => ArcaneOtpInput.indexed(digits: digits, onDigitsChanged: change);

Widget _itemExample(ValueChanged<Uri>? onNavigate) => ArcaneItem(
  href: '#/jaspr/docs',
  onNavigate: onNavigate,
  child: const Text('Clickable item row'),
);

Widget _kbdExample() => const ArcaneKbd.combo(['Cmd', 'K']);

Widget _menubarExample() {
  // Selecting an example command dismisses the menu.
  void dismiss() {}
  return ArcaneMenubar(
    menus: [
      ArcaneMenubarMenu(
        label: 'File',
        items: [
          MenuItemAction(label: 'New', onSelect: dismiss),
          MenuItemAction(label: 'Open', onSelect: dismiss),
          const MenuItemSeparator(),
          MenuItemAction(label: 'Exit', onSelect: dismiss),
        ],
      ),
      ArcaneMenubarMenu(
        label: 'Edit',
        items: [
          MenuItemAction(label: 'Undo', onSelect: dismiss),
          MenuItemAction(label: 'Redo', onSelect: dismiss),
        ],
      ),
    ],
  );
}

Widget _navigationMenuExample() => const ArcaneNavDropdown(
  label: 'Products',
  width: 280,
  content: ArcaneBox(
    padding: PaddingPreset.md,
    child: Collection(
      gap: 8,
      children: [Text('Core UI'), Text('Documentation'), Text('Templates')],
    ),
  ),
);

Widget _paginationExample(int page, ValueChanged<int> turn) =>
    ArcanePagination(currentPage: page, totalPages: 8, onPageChange: turn);

Widget _popoverExample(bool open, ValueChanged<bool> show) => ArcanePopover(
  isOpen: open,
  onOpenChange: show,
  trigger: Button.secondary(label: 'Open popover', onPressed: () {}),
  content: const Text('Popover content'),
);

Widget _progressExample(double progress, ValueChanged<double> change) =>
    ArcaneBox(
      maxWidth: 420,
      child: Collection(
        gap: 8,
        children: [
          ArcaneProgressBar(value: progress, showValue: true),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              ArcaneCircularProgress(
                value: progress,
                size: 72,
                label: 'Completed',
              ),
              const ArcaneLoadingSpinner(),
            ],
          ),
          Button.secondary(
            label: progress >= 1 ? 'Restart progress' : 'Advance progress',
            onPressed: () =>
                change(progress >= 1 ? 0 : (progress + .2).clamp(0.0, 1.0)),
          ),
        ],
      ),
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

Widget _resizableExample() => LayoutBuilder(
  builder: (context, bounds) {
    const native = bool.fromEnvironment('dart.library.ui');
    final narrow = native && bounds.maxWidth < 560;
    final padding = narrow ? const EdgeInsets.all(8) : null;
    final compactAscii =
        !native &&
        context.theme.controls?.buttonStyle == ButtonStyleId.ascii &&
        bounds.maxWidth <= 400 * bounds.textScale;
    return ArcaneResizable.sidebarLayout(
      // Keep the original line box and card insets until device pixel rounding.
      height: switch (context.theme.controls?.buttonStyle) {
        ButtonStyleId.ascii => 3 * 25.6,
        ButtonStyleId.neon => 42 + 25.6,
        // The original main panel wraps below 239px of sample width.
        // Keep its two lines of height with the narrower mobile card insets.
        ButtonStyleId.neubrutalism =>
          76 + (bounds.maxWidth < 239 ? 2 : 1) * 27.2,
        ButtonStyleId.neucomic => 74 + 24.0,
        ButtonStyleId.win95 => 32 + 25.6,
        _ => 50 + 25.6,
      },
      sidebarSize: compactAscii ? 40 : (narrow ? 36 : 25),
      sidebar: Card(padding: padding, child: const Text('Sidebar')),
      content: Card(padding: padding, child: const Text('Main content')),
    );
  },
);

Widget _scrollAreaExample() => ArcaneScrollArea.vertical(
  height: 150,
  label: 'Rows',
  child: Collection(
    gap: 8,
    children: [for (var row = 1; row <= 7; row++) Text('Row $row')],
  ),
);

Widget _selectExample(String plan, ValueChanged<String> change) => ArcaneSelect(
  label: 'Plan',
  value: plan,
  options: const [
    ArcaneSelectOption(label: 'Starter', value: 'starter'),
    ArcaneSelectOption(label: 'Pro', value: 'pro'),
    ArcaneSelectOption(label: 'Enterprise', value: 'enterprise'),
  ],
  onChanged: change,
);

Widget _separatorExample() => const ArcaneSeparator.withLabel(label: 'OR');

Widget _sheetExample(bool open, ValueChanged<bool> show) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    Button.secondary(label: 'Open sheet', onPressed: () => show(true)),
    ArcaneSheet.bottom(
      isOpen: open,
      onClose: () => show(false),
      child: const Text('Sheet content'),
    ),
  ],
);

Widget _sidebarExample() => const ArcaneSidebar(
  width: 240,
  showCollapseToggle: false,
  header: Text('Workspace'),
  footer: Text('v2.9'),
  children: [
    ArcaneSidebarItem(label: 'Dashboard', selected: true),
    ArcaneSidebarItem(label: 'Projects'),
    ArcaneSidebarItem(label: 'Settings'),
  ],
);

Widget _skeletonExample() => const ArcaneSkeletonCard();

Widget _sliderExample(double volume, ValueChanged<double> change) =>
    ArcaneSlider(label: 'Volume', value: volume, onChanged: change);

Widget _sonnerExample(ToastManager manager) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    ArcaneSonner(manager: manager, position: ToastPosition.topRight),
    Button.secondary(
      label: 'Show toast',
      onPressed: () => manager.success(
        'Sonner-compatible toast stack',
        title: 'Notification',
      ),
    ),
  ],
);

Widget _spinnerExample() => const Wrap(
  alignment: WrapAlignment.center,
  crossAxisAlignment: WrapCrossAlignment.center,
  spacing: 8,
  runSpacing: 8,
  children: [ArcaneSpinner(), Text.body('Loading workspace')],
);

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
  headers: ['Name', 'Role'],
  rows: [
    [Text('Alex'), Text('Admin')],
    [Text('Sam'), Text('Editor')],
    [Text('Rae'), Text('Viewer')],
  ],
);

Widget _tabsExample() => const ArcaneTabs(
  label: 'Account and billing',
  tabs: [
    ArcaneTabItem(label: 'Account', content: Text('Account tab content')),
    ArcaneTabItem(label: 'Billing', content: Text('Billing tab content')),
  ],
);

Widget _textareaExample(String message, ValueChanged<String> change) =>
    TextArea(
      label: 'Message',
      placeholder: 'Type your message',
      rows: 4,
      value: message,
      onChanged: change,
    );

Widget _toggleExample(bool bold, ValueChanged<bool> change) => Center(
  child: ArcaneToggleButton(value: bold, label: 'Bold', onChanged: change),
);

Widget _toggleGroupExample(String alignment, ValueChanged<String> change) =>
    Center(
      child: ArcaneToggleGroup(
        ariaLabel: 'Alignment',
        value: alignment,
        items: [
          ToggleGroupItem.text('left', label: 'Left'),
          ToggleGroupItem.text('center', label: 'Center'),
          ToggleGroupItem.text('right', label: 'Right'),
        ],
        onChanged: (value) {
          if (value != null) change(value);
        },
      ),
    );

Widget _tooltipExample() => ArcaneTooltip(
  text: 'This is a tooltip',
  child: Button.secondary(label: 'Hover target', onPressed: () {}),
);

Widget _typographyExample() => const Collection(
  gap: 8,
  fillWidth: false,
  children: [
    Text.heading2('Typography Preview'),
    Text.body('Readable hierarchy and spacing.'),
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
        crossAxisAlignment: WrapCrossAlignment.center,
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
  Widget tile(String label, Background background, TextColor color) => Builder(
    builder: (context) {
      final theme = context.theme;
      final ascii = theme.controls?.buttonStyle == ButtonStyleId.ascii;
      final palette = theme.colors.roles;
      final ink = Color(switch (background) {
        Background.primary => palette?.primary ?? theme.colors.accent,
        Background.info => palette?.accentForeground ?? theme.colors.ink,
        _ => theme.colors.ink,
      });
      return ArcaneBox(
        width: ascii ? 144 : 120,
        padding: PaddingPreset.lg,
        background: background,
        border: BorderPreset.standard,
        borderRadius: Radius.md,
        child: ascii
            ? Collection(
                gap: 4,
                children: [
                  for (final line in ['░▒▓██▓▒░', label])
                    Text.body(
                      line,
                      style: TextStyle(color: ink),
                      textAlign: TextAlign.center,
                    ),
                ],
              )
            : Text.body(label, color: color, textAlign: TextAlign.center),
      );
    },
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
      crossAxisAlignment: WrapCrossAlignment.center,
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
      crossAxisAlignment: WrapCrossAlignment.center,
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
      crossAxisAlignment: WrapCrossAlignment.center,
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

Widget _slotCounterExample(bool running, ValueChanged<bool> change) =>
    Collection(
      children: [
        ArcaneSlotCounter(
          minValue: 10,
          maxValue: 90,
          fixedValue: running ? null : 24,
          suffix: 'ms',
          label: 'Example response time',
          autoStart: running,
          key: Key('counter-$running'),
        ),
        Button.secondary(
          label: running ? 'Pause counter' : 'Run counter',
          onPressed: () => change(!running),
        ),
      ],
    );

Widget _specRowExample() => const Collection(
  children: [
    ArcaneSpecRow(label: 'Storage', value: '128 GB'),
    ArcaneSpecRow(label: 'Memory', value: '16 GB'),
    ArcaneSpecRow(label: 'Status', value: 'Ready', highlight: true),
  ],
);

Widget _timePickerExample(TimeOfDay? time, ValueChanged<TimeOfDay?> change) =>
    Collection(
      fillWidth: false,
      children: [
        ArcaneTimePicker(
          label: 'Start time',
          value: time,
          use24Hour: true,
          minuteInterval: 15,
          onChanged: change,
        ),
        Text(
          time == null
              ? 'No time selected'
              : 'Selected: ${time.format(use24Hour: true)}',
        ),
      ],
    );

Widget _scrollRailExample(int section, ValueChanged<int> change) =>
    ArcaneScrollRailLayout(
      railWidth: 140,
      rail: ArcaneScrollArea.vertical(
        height: 224,
        child: Collection(
          children: [
            for (int index = 1; index <= 12; index++)
              Button.ghost(
                label: 'Section $index',
                onPressed: () => change(index),
              ),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text('Section $section'),
      ),
    );

Widget _promoExample(String choice, ValueChanged<String> change) => Collection(
  children: [
    ArcaneTopAnnouncementBar(
      message: 'Top announcement preview',
      ctaText: 'Select',
      onCtaClick: () => change('Top announcement selected'),
    ),
    ArcaneInlineHeroBanner(
      message: 'Inline announcement preview',
      ctaText: 'Select',
      onCtaClick: () => change('Inline announcement selected'),
    ),
    Text(choice),
  ],
);

Widget _ctaCardExample(bool created, ValueChanged<bool> change) => CtaCard(
  title: created ? 'Workspace created' : 'Create a workspace',
  description: 'An example action surface with a full perimeter.',
  ctaText: created ? 'Create another' : 'Create workspace',
  height: 280,
  onTap: () => change(!created),
);

Widget _featureCardExample(bool open, ValueChanged<bool> change) => FeatureCard(
  title: 'Component library',
  description: open
      ? 'Library selected. Use the component selector to explore.'
      : 'Forms, navigation, data, and feedback in one visual language.',
  showCta: true,
  ctaText: 'Select library',
  onTap: () => change(!open),
);

Widget _pricingCardExample(bool selected, ValueChanged<bool> change) =>
    PricingCard(
      title: 'Example plan',
      subtitle: 'A specimen, not a purchasable offer.',
      price: r'$12',
      features: const ['One workspace', 'Shared components'],
      excludedFeatures: const ['Additional workspaces'],
      buttonText: selected ? 'Plan selected' : 'Select example',
      onButtonClick: () => change(!selected),
    );

Widget _statCardExample(int count, ValueChanged<int> change) => Collection(
  children: [
    StatCard(
      label: 'Completed tasks',
      value: '$count',
      trend: '+12',
      description: 'Example dataset',
    ),
    Button.secondary(
      label: 'Complete a task',
      onPressed: () => change(count + 1),
    ),
  ],
);

Widget _testimonialCardExample() => const TestimonialCard(
  quote: 'A sample quotation to inspect the typography, rating, and author layout.',
  authorName: 'Example author',
  authorTitle: 'Component specimen',
  rating: 4,
);

Widget _flexiCardsExample(String choice, ValueChanged<String> change) {
  final items = [
    FlexiCardItem(
      icon: ArcaneIcon.box(),
      shortText: 'Structure',
      longText: 'Hover, focus, or select a card to explore its content.',
      onTap: () => change('Structure selected'),
    ),
    FlexiCardItem(
      icon: ArcaneIcon.settings(),
      shortText: 'Details',
      longText: 'The surrounding cards adjust to make room.',
      onTap: () => change('Details selected'),
    ),
  ];
  return Collection(
    children: [
      ArcaneFlexiCards(items: items, gap: 12),
      ArcaneFlexiCardsSimple(items: items, gap: 12),
      Text(choice),
    ],
  );
}

Widget _flowExample(String choice, ValueChanged<String> change) => Wrap(
  spacing: 12,
  runSpacing: 12,
  children: [
    for (final label in ['Paper', 'Ink', 'Line', 'Type', 'Motion'])
      Button(
        label: label,
        variant: choice == label
            ? ButtonVariant.primary
            : ButtonVariant.secondary,
        onPressed: () => change(label),
      ),
  ],
);

Widget _gutterExample() => const Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    Text('Small space'),
    Gutter.small(),
    ArcaneSeparator(),
    Gutter.large(),
    Text('Large space'),
  ],
);

Widget _galleryExample(String choice, ValueChanged<String> change) =>
    Collection(
      children: [
        ArcaneGallery(
          ariaLabel: 'Typography studies',
          layout: ArcaneGalleryLayout.grid,
          minColumnWidth: 130,
          draggableTiles: true,
          tiles: [
            for (final (title, caption) in const [
              ('Aa', 'Letters'),
              ('01', 'Numerals'),
              ('+/', 'Symbols'),
            ])
              ArcaneGalleryTile(
                title: caption,
                dragId: title,
                media: const ArcaneGalleryMedia(aspectRatio: 1),
                mediaChild: Center(child: Text.heading('$title ')),
                onTap: () => change(title),
              ),
          ],
        ),
        Text(choice),
      ],
    );

Widget _nativeSelectExample(String value, ValueChanged<String> change) =>
    Collection(
      children: [
        ArcaneSelect(
          label: 'Environment',
          value: value,
          options: const [
            ArcaneSelectOption(value: 'preview', label: 'Preview'),
            ArcaneSelectOption(value: 'production', label: 'Production'),
            ArcaneSelectOption(
              value: 'disabled',
              label: 'Unavailable',
              disabled: true,
            ),
          ],
          onChanged: change,
        ),
        Text('Selected: $value'),
      ],
    );

Widget _checkListExample() => const ArcaneCheckList(
  items: [
    'Keyboard access',
    'Paper and ink palettes',
    'Reduced-motion support',
  ],
);

Widget _toastExample(bool visible, ValueChanged<bool> show) => Collection(
  children: [
    Button.secondary(label: 'Show notification', onPressed: () => show(true)),
    if (visible)
      ArcaneToast(
        title: 'Saved',
        message: 'Changes saved locally.',
        onClose: () => show(false),
      )
    else
      const Text('Notifications dismiss after four seconds.'),
  ],
);
