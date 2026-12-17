import 'package:arcane_ui/arcane_ui.dart';

part 'demos/examples.dart';
part 'demos/snippets.dart';

String? componentCode(String? component) => _snippets[component];

/// Each controlled example owns its value for the lifetime of this preview.
/// Switching articles remounts it even when both examples use the same type.
Widget? componentDemo(String? component) {
  if (component == null) return null;
  Widget edit<T>(T initial, Widget Function(T, ValueChanged<T>) example) =>
      _Interactive<T>(initial, example, key: Key(component));

  return switch (component) {
    'accordion' => _accordionExample(),
    'alert' => _alertExample(),
    'alert-dialog' => edit(false, _alertDialogExample),
    'aspect-ratio' => _aspectRatioExample(),
    'avatar' => _avatarExample(),
    'badge' => _badgeExample(),
    'breadcrumb' => edit(2, _breadcrumbExample),
    'button' => edit((count: 0, result: ''), _buttonExample),
    'button-group' => edit('Choose an action.', _buttonGroupExample),
    'calendar' => edit(DateTime(2026, 4, 24), _calendarExample),
    'card' => _cardExample(),
    'carousel' => _carouselExample(),
    'chart' => _chartExample(),
    'checkbox' => edit(<ComponentSize>{
      ComponentSize.md,
      ComponentSize.lg,
    }, _checkboxExample),
    'collapsible' => _collapsibleExample(),
    'combobox' => edit<String?>(null, _comboboxExample),
    'command' => edit((open: false, choice: 'Inbox'), _commandExample),
    'context-menu' => edit('Draft', _contextMenuExample),
    'data-table' => _dataTableExample(),
    'date-picker' => edit<DateTime?>(DateTime(2026, 4, 24), _datePickerExample),
    'dialog' => edit(false, _dialogExample),
    'direction' => edit(false, _directionExample),
    'drawer' => edit(false, _drawerExample),
    'dropdown-menu' => edit((
      action: 'Select a menu action.',
      status: true,
      details: false,
      density: 'Comfortable',
    ), _dropdownMenuExample),
    'empty' => edit(false, _emptyExample),
    'field' => edit('', _fieldExample),
    'hover-card' => _hoverCardExample(),
    'input' => edit('', _inputExample),
    'input-group' => edit((first: '', last: ''), _inputGroupExample),
    'input-otp' => edit('', _inputOtpExample),
    'item' => edit(false, _itemExample),
    'kbd' => _kbdExample(),
    'menubar' => edit('Draft', _menubarExample),
    'navigation-menu' => edit('Overview', _navigationMenuExample),
    'pagination' => edit(1, _paginationExample),
    'popover' => _popoverExample(),
    'progress' => edit(3, _progressExample),
    'radio-group' => edit('starter', _radioGroupExample),
    'resizable' => _resizableExample(),
    'scroll-area' => _scrollAreaExample(),
    'select' => edit('English', _selectExample),
    'separator' => _separatorExample(),
    'sheet' => edit(false, _sheetExample),
    'sidebar' => edit('Notes', _sidebarExample),
    'skeleton' => edit(true, _skeletonExample),
    'slider' => edit(65.0, _sliderExample),
    'sonner' => const _Notifications(),
    'spinner' => _spinnerExample(),
    'switch' => edit(<ComponentSize>{
      ComponentSize.md,
      ComponentSize.lg,
    }, _switchExample),
    'table' => _tableExample(),
    'tabs' => _tabsExample(),
    'textarea' => edit('', _textareaExample),
    'toggle' => edit(false, _toggleExample),
    'toggle-group' => edit<String?>('List', _toggleGroupExample),
    'tooltip' => edit(false, _tooltipExample),
    'typography' => _typographyExample(),
    'aliases' => edit('', _aliasesExample),
    'borders' => _bordersExample(),
    'colors' => _colorsExample(),
    'display' => _displayExample(),
    'effects' => edit(true, _effectsExample),
    'spacing' => edit('', _spacingExample),
    'styling' => edit((elevated: true, result: ''), _stylingExample),
    'theming' => edit('', _themingExample),
    'tokens' => edit('', _tokensExample),
    'typography-styles' => _typographyStylesExample(),
    _ => null,
  };
}

class _Interactive<T> extends StatefulWidget {
  final T initial;
  final Widget Function(T, ValueChanged<T>) example;
  const _Interactive(this.initial, this.example, {super.key});

  @override
  State<_Interactive<T>> createState() => _InteractiveState<T>();
}

class _InteractiveState<T> extends State<_Interactive<T>> {
  late T value = widget.initial;

  @override
  Widget build(BuildContext context) =>
      widget.example(value, (next) => setState(() => value = next));
}

class _Notifications extends StatefulWidget {
  const _Notifications();

  @override
  State<_Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<_Notifications> {
  final manager = ToastManager();

  @override
  Widget build(BuildContext context) => _sonnerExample(manager);

  @override
  void dispose() => manager.dispose();
}
