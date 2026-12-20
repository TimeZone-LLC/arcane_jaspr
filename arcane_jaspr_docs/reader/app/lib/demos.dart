import 'package:arcane_ui/arcane_ui.dart';

part 'demos/examples.dart';
part 'demos/snippets.dart';

// Keep the source registry's order for the showcase pickers and search.
Iterable<String> get componentNames => _jasprSnippets.keys;

String? jasprCode(String? component) => _jasprSnippets[component];

String? componentCode(String? component) => _snippets[component];

/// Each controlled example owns its value for the lifetime of this preview.
/// Switching articles remounts it even when both examples use the same type.
Widget? componentDemo(String? component, {ValueChanged<Uri>? onNavigate}) {
  if (component == null) return null;
  Widget edit<T>(T initial, Widget Function(T, ValueChanged<T>) example) =>
      _Interactive<T>(initial, example, key: Key(component));
  Widget actions<T>(T initial, Widget Function(T, ValueChanged<T>) example) =>
      _ActionDemo<T>(initial, example, key: Key(component));

  return switch (component) {
    'accordion' => _accordionExample(),
    'alert' => _alertExample(),
    'alert-dialog' => edit((
      alert: false,
      confirm: false,
      result: 'Open either dialog.',
    ), _alertDialogExample),
    'aspect-ratio' => _aspectRatioExample(),
    'avatar' => _avatarExample(),
    'badge' => _badgeExample(),
    'breadcrumb' => _breadcrumbExample(onNavigate),
    'button' => actions((count: 0, result: ''), _buttonExample),
    'button-group' => edit('Choose an action.', _buttonGroupExample),
    'calendar' => edit(DateTime(2026, 4, 24), _calendarExample),
    'card' => _cardExample(),
    'carousel' => _carouselExample(),
    'chart' => _chartExample(),
    'checkbox' => actions(<ComponentSize>{
      ComponentSize.md,
      ComponentSize.lg,
    }, _checkboxExample),
    'collapsible' => _collapsibleExample(),
    'combobox' => edit('jaspr', _comboboxExample),
    'command' => edit(false, _commandExample),
    'context-menu' => edit((
      action: 'Open the context menu.',
      pinned: true,
      details: false,
    ), _contextMenuExample),
    'data-table' => _dataTableExample(),
    'date-picker' => edit<DateTime?>(DateTime(2026, 4, 24), _datePickerExample),
    'dialog' => edit(false, _dialogExample),
    'direction' => _directionExample(),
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
    'input-group' => edit((
      search: '',
      result: '',
    ), (state, change) => _inputGroupExample(state, change, _snippets.keys)),
    'input-otp' => edit('123456'.split(''), _inputOtpExample),
    'item' => _itemExample(onNavigate),
    'kbd' => _kbdExample(),
    'menubar' => _menubarExample(),
    'navigation-menu' => _navigationMenuExample(),
    'pagination' => edit(2, _paginationExample),
    'popover' => edit(false, _popoverExample),
    'progress' => actions(0.4, _progressExample),
    'radio-group' => edit('starter', _radioGroupExample),
    'resizable' => _resizableExample(),
    'scroll-area' => _scrollAreaExample(),
    'select' => edit('pro', _selectExample),
    'separator' => _separatorExample(),
    'sheet' => edit(false, _sheetExample),
    'sidebar' => _sidebarExample(),
    'skeleton' => _skeletonExample(),
    'slider' => edit(42.0, _sliderExample),
    'sonner' => const _Notifications(),
    'spinner' => _spinnerExample(),
    'switch' => edit(<ComponentSize>{
      ComponentSize.md,
      ComponentSize.lg,
    }, _switchExample),
    'table' => _tableExample(),
    'tabs' => _tabsExample(),
    'textarea' => edit('', _textareaExample),
    'toggle' => edit(true, _toggleExample),
    'toggle-group' => edit('left', _toggleGroupExample),
    'tooltip' => _tooltipExample(),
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
    'slot-counter' => edit(true, _slotCounterExample),
    'spec-row' => _specRowExample(),
    'time-picker' => edit<TimeOfDay?>(
      const TimeOfDay(hour: 9, minute: 30),
      _timePickerExample,
    ),
    'scroll-rail' => edit(1, _scrollRailExample),
    'promo' => edit('Select or dismiss either announcement.', _promoExample),
    'cta-card' => edit(false, _ctaCardExample),
    'feature-card' => edit(false, _featureCardExample),
    'pricing-card' => edit(false, _pricingCardExample),
    'stat-card' => edit(128, _statCardExample),
    'testimonial-card' => _testimonialCardExample(),
    'flexi-cards' => edit('Select either card.', _flexiCardsExample),
    'flow' => edit('', _flowExample),
    'gutter' => _gutterExample(),
    'gallery' => edit('Select or move a type study.', _galleryExample),
    'native-select' => edit('preview', _nativeSelectExample),
    'check-list' => _checkListExample(),
    'toast' => edit(false, _toastExample),
    _ => null,
  };
}

// Place the stage padding next to the actions so that the host can count
// transparent tap targets toward it. Outside a stage, examples stay unpadded.
Widget? paddedActionDemo(Widget demo, double inset) =>
    demo is _ActionDemo ? demo.padded(inset) : null;

class _ActionDemo<T> extends _Interactive<T> {
  const _ActionDemo(super.initial, super.example, {super.key});

  _ActionDemo<T> padded(double inset) => _ActionDemo<T>(
    initial,
    (value, update) => Padding(
      padding: EdgeInsets.symmetric(vertical: inset),
      child: example(value, update),
    ),
    key: key,
  );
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
