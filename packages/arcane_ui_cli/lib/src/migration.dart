import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart'
    show Element, TypeAliasElement;
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:arcane_ui/arcane_ui.dart' show PanelExtent, linkDestination;
import 'package:arcane_ui_cli/src/inventory.dart';
import 'package:path/path.dart' as p;

final _hostOnly = RegExp(
  r'^(dart:(html|js|io|ffi|ui)|package:(flutter|jaspr|web/|universal_web/|arcane_jaspr|arcane_ui_(jaspr|flutter)))',
);
void validateImports(String folder) {
  for (final file in dartFiles(folder)) {
    final unit = parseString(content: file.readAsStringSync()).unit;
    for (final directive in unit.directives.whereType<NamespaceDirective>()) {
      for (final uri in [
        directive.uri,
        ...directive.configurations.map((d) => d.uri),
      ]) {
        if (_hostOnly.hasMatch(uri.stringValue ?? '')) {
          throw FormatException(
            '${file.path} uses $uri. Move host code to the matching adapter.',
          );
        }
      }
    }
  }
}

typedef _Edit = ({int start, int end, String replacement});

String? _argb(String css) {
  if (!RegExp(r'^#(?:[a-fA-F0-9]{3,4}|[a-fA-F0-9]{6}|[a-fA-F0-9]{8})$')
      .hasMatch(css)) {
    return null;
  }
  var hex = css.substring(1);
  if (hex.length <= 4) hex = hex.split('').map((c) => '$c$c').join();
  return (hex.length == 8 ? hex.substring(6) : 'ff') + hex.substring(0, 6);
}

double? _pixels(String css) {
  if (css == '0') return 0;
  final match = RegExp(r'^(\d+(?:\.\d+)?)px$').firstMatch(css);
  if (match == null) return null;
  final number = double.parse(match[1]!);
  return number.isFinite ? number : null;
}

String? _transition(String css, String ns) {
  final match = RegExp(
    r'^(\d+|\d*\.\d+)(ms|s)(?:\s+(ease|ease-in|ease-out|ease-in-out|linear|cubic-bezier\(\s*0?\.68\s*,\s*-0?\.55\s*,\s*0?\.265\s*,\s*1\.55\s*\)))?$',
  ).firstMatch(css.trim());
  if (match == null) return null;
  final parts = match[1]!.split('.');
  final precision = match[2] == 'ms' ? 3 : 6;
  final fraction = parts.length == 1
      ? ''
      : parts.last.replaceFirst(RegExp(r'0+$'), '');
  if (fraction.length > precision) return null;
  final micros = int.tryParse(
    '${parts.first}${fraction.padRight(precision, '0')}',
  );
  if (micros == null || micros > 9007199254740991) return null;
  final duration = micros % 1000 == 0
      ? 'milliseconds: ${micros ~/ 1000}'
      : 'microseconds: $micros';
  final curve = switch (match[3]) {
    'ease-in' => 'easeIn',
    'ease-out' => 'easeOut',
    'ease-in-out' => 'easeInOut',
    'linear' => 'linear',
    final String value when value.startsWith('cubic-bezier(') => 'bounce',
    _ => 'ease',
  };
  return 'const ${ns}MotionTiming(Duration($duration), ${ns}Easing.$curve)';
}

String? _padding(
  String css,
  String ns, {
  bool section = false,
  bool contextual = false,
}) {
  if (section) {
    if (css == '4rem') css = '64px';
    css = '$css 0';
  }
  final sides = css.trim().split(RegExp(r'\s+')).map(_pixels).toList();
  if (sides.contains(null)) return null;
  final values = sides.cast<double>();
  final type = section || contextual ? 'const ' : 'const ${ns}EdgeInsets';
  return switch (values) {
    [final all] => '$type.all($all)',
    [final y, final x] => '$type.symmetric(horizontal: $x, vertical: $y)',
    [final top, final x, final bottom] =>
      '$type.fromLTRB($x, $top, $x, $bottom)',
    [final top, final right, final bottom, final left] =>
      '$type.fromLTRB($left, $top, $right, $bottom)',
    _ => null,
  };
}

void _checkDrawerLengths(Iterable<NamedArgument> args) {
  // Both APIs accept String, so a type check cannot catch CSS that
  // would silently fall back to a preset on native targets.
  for (final arg in args) {
    final key = arg.name.lexeme;
    if (key != 'width' && key != 'height') continue;
    final value = arg.argumentExpression;
    if (value is NullLiteral) continue;
    if (value is! SimpleStringLiteral ||
        PanelExtent.parse(value.value) == null) {
      throw FormatException(
        'ArcaneDrawer.$key needs a length literal such as "320px", "40%" or "min(60vw, 24rem)". '
        'Check computed dimensions manually or use DrawerSize.',
      );
    }
  }
}

// The original section uses 4rem vertically and zero horizontally. Use
// the same 16px root as the other migrated gaps. A legacy toast keeps
// its own position even when the containing queue is on a different edge.
void _preserveDefault(
  InstanceCreationExpression node,
  String type,
  List<_Edit> edits,
) {
  final (key, value) = switch (type) {
    'ArcaneCarouselSection' => ('padding', 'const .symmetric(vertical: 64)'),
    'ToastData' => ('position', '.bottomRight'),
    _ => throw ArgumentError.value(type),
  };
  final args = node.argumentList.arguments.whereType<NamedArgument>();
  if (args.any((arg) => arg.name.lexeme == key)) return;
  final start = node.argumentList.leftParenthesis.end;
  edits.add((start: start, end: start, replacement: '$key: $value, '));
}

// A web click listener runs before the anchor or form's default action.
// A shared button normally gives its handler exclusive control.
void _preservePress(
  InstanceCreationExpression node,
  List<_Edit> edits, {
  bool navigates = false,
}) {
  final arguments = {
    for (final arg in node.argumentList.arguments.whereType<NamedArgument>())
      arg.name.lexeme: arg.argumentExpression,
  };
  if (arguments['onPressed'] == null ||
      arguments['onPressed'] is NullLiteral ||
      arguments.containsKey('preserveDefaultAction')) {
    return;
  }
  final href = arguments['href'];
  if (!navigates &&
      (href == null || href is NullLiteral) &&
      !arguments.containsKey('type')) {
    return;
  }
  final start = node.argumentList.leftParenthesis.end;
  edits.add((
    start: start,
    end: start,
    replacement: 'preserveDefaultAction: true, ',
  ));
}

// Convert a direct navigation action only when its owner, target and browser
// behavior are known. Do not discard a second action or a computed option.
String? _navigationTarget(Expression value) {
  if (value is! MethodInvocation) return null;
  final method = value.methodName.element;
  if (method?.name != 'navigate' ||
      method?.enclosingElement?.name != 'ArcaneInteraction' ||
      method?.library?.uri.toString() !=
          'package:arcane_jaspr/core/interaction/interaction.dart') {
    return null;
  }
  final args = value.argumentList.arguments;
  if (args.isEmpty || args.length > 2) return null;
  if (args.length == 2) {
    final option = args.last;
    if (option is! NamedArgument ||
        option.name.lexeme != 'external' ||
        option.argumentExpression is! BooleanLiteral ||
        (option.argumentExpression as BooleanLiteral).value) {
      return null;
    }
  }
  final url = args.first;
  if (url is! SimpleStringLiteral || linkDestination(url.value) == null) {
    return null;
  }
  return url.toSource();
}

void _migrateActions(
  InstanceCreationExpression node,
  String target,
  List<_Edit> edits,
) {
  final args = node.argumentList.arguments.whereType<NamedArgument>();
  final keys = args.map((arg) => arg.name.lexeme).toSet();
  final button = const {
    'Button',
    'ButtonProps',
    'IconButton',
    'Fab',
  }.contains(target);
  if (button) {
    final action = args.where((arg) => arg.name.lexeme == 'action').firstOrNull;
    if (action != null) {
      final url = _navigationTarget(action.argumentExpression);
      if (url == null || keys.contains('href') || keys.contains('type')) {
        throw FormatException(
          'Review $target.action. Keep browser interactions in the web host. '
          'Use onPressed for a shared callback, href for one destination or ButtonType.submit and ButtonType.reset for the surrounding form. '
          'Preserve the order of any composed actions.',
        );
      }
      edits.add((
        start: action.offset,
        end: action.end,
        replacement: 'href: $url',
      ));
    }
    _preservePress(node, edits, navigates: action != null);
    return;
  }
  for (final key in keys) {
    final handler = switch (key) {
      'onSubmitAction' => 'onSubmitted',
      'onSelectAction' => 'onSelect',
      'onChangeAction' || 'onChangedAction' => switch (target) {
        'SliderProps' ||
        'ArcaneSlider' => 'onChanged for a value or onRangeChanged for a range',
        'ToggleGroupProps' || 'ArcaneToggleGroup' =>
          'onChanged for one choice or onMultiChanged for multiple choices',
        _ => 'onChanged',
      },
      'action' when target == 'MenuItemAction' => 'onSelect',
      'action' when target == 'MenuItemCheckbox' || target == 'MenuItemRadio' =>
        'onChanged',
      _ => null,
    };
    if (handler != null) {
      throw FormatException(
        'Review $target.$key. Use $handler in shared code. '
        'Keep browser interactions in the web host and preserve any existing callback.',
      );
    }
  }
  if ((target == 'TextInput' || target == 'TextInputProps') &&
      (keys.contains('formId') || keys.contains('fieldName'))) {
    throw FormatException(
      'Review $target formId and fieldName. Keep DOM form bindings in the web host. '
      'Use ArcaneFormProvider, onChanged and onSubmitted for shared form state.',
    );
  }
}

// An installed CLI can migrate a project after Jaspr has been removed.
// Resolve the proposed calls and restrict validation to the old imports.
class _PreviewCalls extends RecursiveAstVisitor<void> {
  final List<ImportDirective> imports;
  final edits = <_Edit>[];
  _PreviewCalls(this.imports);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    super.visitInstanceCreationExpression(node);
    final name = node.constructorName;
    final element = name.element;
    final target = element?.enclosingElement.name;
    final uri = element?.library.uri.toString();
    if (target == null ||
        !imports.any(
          (i) =>
              i.prefix?.name == name.type.importPrefix?.name.lexeme &&
              _importsName(i, target),
        )) {
      return;
    }
    switch ((target, uri)) {
      case ('Button', 'package:arcane_ui/src/widgets.dart'):
      case ('IconButton' || 'Fab', 'package:arcane_ui/src/screens.dart'):
        _preservePress(node, edits);
      case ('ArcaneDrawer', 'package:arcane_ui/src/overlay.dart'):
        _checkDrawerLengths(
          node.argumentList.arguments.whereType<NamedArgument>(),
        );
      case ('ArcaneCarouselSection', 'package:arcane_ui/src/carousel.dart'):
      case ('ToastData', 'package:arcane_ui/src/toast.dart'):
        _preserveDefault(node, target, edits);
    }
  }
}

bool _importsName(ImportDirective node, String name) => node.combinators.every(
  (part) => switch (part) {
    ShowCombinator() => part.shownNames.any((n) => n.name == name),
    HideCombinator() => !part.hiddenNames.any((n) => n.name == name),
  },
);

// The documentation app imports these components directly. Several are
// absent from the web package's main export, although their props are public.
const _nativeSelect = 'package:arcane_jaspr/component/input/native_select.dart';
const _flexiCards = 'package:arcane_jaspr/component/card/flexi_cards.dart';
const _checks = 'package:arcane_jaspr/component/view/check_list.dart';
const _slots = 'package:arcane_jaspr/component/view/slot_counter.dart';
const _specs = 'package:arcane_jaspr/component/view/spec_row.dart';
const _components = {
  _nativeSelect,
  _flexiCards,
  _checks,
  _slots,
  _specs,
  'package:arcane_jaspr/component/input/button.dart',
  'package:arcane_jaspr/component/typography/text.dart',
  'package:arcane_jaspr/component/layout/flow.dart',
  'package:arcane_jaspr/component/input/time_picker.dart',
};

const _decorationUri =
    'package:arcane_jaspr/core/decoration/arcane_decoration.dart';
const _themeImports = {
  'package:arcane_jaspr_minimalism/arcane_jaspr_minimalism.dart':
      'MinimalismStylesheet',
  'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart': 'AsciiStylesheet',
  'package:arcane_jaspr_shadcn/arcane_jaspr_shadcn.dart': 'ShadcnStylesheet',
  'package:arcane_jaspr_neon/arcane_jaspr_neon.dart': 'NeonStylesheet',
  'package:arcane_jaspr_neubrutalism/arcane_jaspr_neubrutalism.dart':
      'NeubrutalismStylesheet',
  'package:arcane_jaspr_win95/arcane_jaspr_win95.dart': 'Win95Stylesheet',
};
const _providerUri = 'package:arcane_jaspr/core/theme_provider.dart';
const _themeHelp =
    'Use ArcaneThemeProvider(theme: ArcaneTheme.shadcn, child: home) with '
    'your chosen preset. Move custom stylesheet options to typed theme tokens. '
    'Keep CSS, stylesheet access and renderer objects in the web host.';

/// Only convert constructors whose owners are known. Different libraries may
/// export the same class name and configured stylesheets carry extra choices.
String? _preset(Expression value) {
  if (value is! InstanceCreationExpression) return null;
  final ctor = value.constructorName.element;
  if (ctor == null || ctor.name != 'new') return null;
  final args = value.argumentList.arguments;
  final preset = switch ((
    ctor.enclosingElement.name,
    ctor.library.uri.toString(),
  )) {
    (
      'ShadcnStylesheet',
      'package:arcane_jaspr_shadcn/src/shadcn_stylesheet.dart',
    ) =>
      'shadcn',
    (
      'AsciiStylesheet',
      'package:arcane_jaspr_ascii/src/ascii_stylesheet.dart',
    ) =>
      'ascii',
    (
      'MinimalismStylesheet',
      'package:arcane_jaspr_minimalism/src/minimalism_stylesheet.dart',
    ) =>
      'minimalism',
    ('NeonStylesheet', 'package:arcane_jaspr_neon/src/neon_stylesheet.dart') =>
      'neon',
    (
      'NeubrutalismStylesheet',
      'package:arcane_jaspr_neubrutalism/src/neubrutalism_stylesheet.dart',
    ) =>
      'neubrutalism',
    (
      'Win95Stylesheet',
      'package:arcane_jaspr_win95/src/win95_stylesheet.dart',
    ) =>
      'win95',
    _ => null,
  };
  if (args.isEmpty) return preset;
  if (preset != 'neubrutalism' || args.length != 1) return null;
  final arg = args.single;
  if (arg is! NamedArgument || arg.name.lexeme != 'variant') return null;
  final variant = switch (arg.argumentExpression) {
    PrefixedIdentifier(:final identifier) => identifier.element,
    PropertyAccess(:final propertyName) => propertyName.element,
    _ => null,
  };
  if (variant?.library?.uri.toString() !=
          'package:arcane_jaspr_neubrutalism/src/neubrutalism_variant.dart' ||
      variant?.enclosingElement?.name != 'NeubrutalismVariant') {
    return null;
  }
  return switch (variant?.name) {
    'neuComic' => 'neuComic',
    'classic' => 'neubrutalism',
    _ => null,
  };
}

/// Transform only calls bound to the original library. A project may declare
/// its own widgets and may have several imports with different prefixes.
class _ConstructorEdits extends RecursiveAstVisitor<void> {
  final List<_Edit> edits;
  final Set<int> renamedTypes;
  _ConstructorEdits(this.edits, this.renamedTypes);

  String? _alias(Element? element) {
    final uri = element?.library?.uri.toString();
    if (uri == _nativeSelect) {
      return switch (element?.name) {
        'ArcaneNativeSelect' => 'ArcaneSelect',
        'ArcaneNativeSelectOption' => 'ArcaneSelectOption',
        _ => null,
      };
    }
    return element is TypeAliasElement
        ? componentAlias(element.name ?? '', element.library.uri.toString())
        : null;
  }

  // Hidden aliases disappear with the original import. Hiding the replacement
  // instead could make a separately imported canonical name unavailable.
  void _removeNames(
    Combinator node,
    List<SimpleIdentifier> names,
    bool Function(SimpleIdentifier) remove,
  ) {
    final kept = names.where((name) => !remove(name)).toSet();
    void erase(int start, int end) =>
        edits.add((start: start, end: end, replacement: ''));
    if (kept.isEmpty) erase(node.offset, node.beginToken.end);
    for (final name in names) {
      if (!kept.contains(name)) erase(name.offset, name.end);
      final comma = name.endToken.next;
      if (comma?.lexeme == ',' && (!kept.contains(name) || name == kept.last)) {
        erase(comma!.offset, comma.end);
      }
    }
    for (final name in kept) {
      name.accept(this);
    }
  }

  String? _importName(SimpleIdentifier name) {
    final uri = name.element?.library?.uri.toString() ?? '';
    if (name.name == 'Icons' &&
        uri == 'package:arcane_jaspr/component/support/icons.dart') {
      return 'ArcaneIcon';
    }
    return _alias(name.element) ??
        rendererEnum(name.name, uri) ??
        rendererWidget('${name.name}()', uri)?.split('.').first;
  }

  // A renderer and its widget can appear in the same show or hide list.
  // Keep one shared name, leaving comments between identifiers intact.
  void _rewriteNames(Combinator node, List<SimpleIdentifier> names) {
    final seen = <String>{};
    _removeNames(node, names, (name) {
      if (node is HideCombinator &&
          (_alias(name.element) != null ||
              (name.name == 'Icons' && _importName(name) == 'ArcaneIcon'))) {
        return true;
      }
      return !seen.add(_importName(name) ?? name.name);
    });
  }

  @override
  void visitHideCombinator(HideCombinator node) =>
      _rewriteNames(node, node.hiddenNames);

  @override
  void visitShowCombinator(ShowCombinator node) =>
      _rewriteNames(node, node.shownNames);

  @override
  void visitNamedType(NamedType node) {
    super.visitNamedType(node);
    final alias = _alias(node.element);
    if (alias != null) {
      renamedTypes.add(node.name.offset);
      edits.add((
        start: node.name.offset,
        end: node.name.end,
        replacement: alias,
      ));
      return;
    }
    // The constructor visitor handles named factories and their arguments.
    // Also migrate explicit declarations and the element types of typed lists.
    if (node.parent is ConstructorName) return;
    final element = node.element;
    final uri = element?.library?.uri.toString() ?? '';
    final replacement =
        rendererEnum(node.name.lexeme, uri) ??
        rendererWidget('${element?.name}()', uri)?.split('.').first;
    if (replacement != null) {
      renamedTypes.add(node.name.offset);
      edits.add((
        start: node.name.offset,
        end: node.name.end,
        replacement: replacement,
      ));
    }
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    final uri = element?.library?.uri.toString() ?? '';
    if (node.parent is! Combinator && isContentStylesheet(node.name, uri)) {
      throw FormatException(
        'Keep ${node.name} in the web host. It contains CSS for browser markup.',
      );
    }
    if (uri == _providerUri &&
        const {
          'stylesheet',
          'stylesheetOrNull',
          'renderers',
          'layouts',
        }.contains(node.name) &&
        node.parent is! Combinator) {
      throw const FormatException(_themeHelp);
    }
    if (node.name == 'variables' &&
        uri == 'package:arcane_jaspr_ascii/src/ascii_stylesheet.dart' &&
        element?.enclosingElement?.name == 'AsciiPalette') {
      throw const FormatException(
        'Keep AsciiPalette.variables CSS in the Jaspr host. Use '
        'AsciiPalette.seed or AsciiScheme.theme for shared controls.',
      );
    }
    if (node.name == 'AsciiMotion' &&
        node.parent is! Combinator &&
        (uri == 'package:arcane_jaspr_ascii/src/motion_stub.dart' ||
            uri == 'package:arcane_jaspr_ascii/src/motion_web.dart')) {
      throw const FormatException(
        'Wrap the affected subtree in AsciiMotionScope and keep enabled and '
        'intensity in screen state. Read AsciiMotionScope.of(context) from a '
        'descendant. Leave custom frame and pointer listeners in the host.',
      );
    }
    final renamed = node.parent is Combinator
        ? _importName(node)
        : _alias(element) ?? rendererEnum(node.name, uri);
    if (renamed != null) {
      if (node.parent is! Combinator) renamedTypes.add(node.offset);
      edits.add((start: node.offset, end: node.end, replacement: renamed));
    } else if (node.name == 'Icons' &&
        uri == 'package:arcane_jaspr/component/support/icons.dart') {
      renamedTypes.add(node.offset);
      edits.add((start: node.offset, end: node.end, replacement: 'ArcaneIcon'));
    }
    super.visitSimpleIdentifier(node);
  }

  // Only change the enum token in this argument. Other flex controls still
  // use MainAxisAlignment and CrossAxisAlignment, even in the same file.
  void _wrapAlignment(NamedArgument arg) {
    final cross = arg.name.lexeme == 'crossAxisAlignment';
    if (!cross && arg.name.lexeme != 'mainAxisAlignment') return;
    final value = arg.argumentExpression;
    final (type, member) = switch (value) {
      PrefixedIdentifier() => (value.prefix, value.identifier),
      PropertyAccess(target: PrefixedIdentifier target) => (
        target.identifier,
        value.propertyName,
      ),
      _ => (null, null),
    };
    final expected = cross ? 'CrossAxisAlignment' : 'MainAxisAlignment';
    if (type == null ||
        type.name != expected ||
        member?.element?.library?.uri.toString() !=
            'package:arcane_jaspr/util/arcane.dart' ||
        member?.element?.enclosingElement?.name != expected ||
        (cross && !const {'start', 'center', 'end'}.contains(member?.name))) {
      throw FormatException(
        'Review FlowProps.${arg.name.lexeme}. Use a direct enum value. '
        'Wrap supports start, center or end across a run.',
      );
    }
    edits.add((
      start: type.offset,
      end: type.end,
      replacement: cross ? 'WrapCrossAlignment' : 'WrapAlignment',
    ));
  }

  // Contextual constructors also work when a selective import excludes Color.
  void _rowStyles(Iterable<NamedArgument> args) {
    for (final arg in args) {
      final key = arg.name.lexeme;
      final value = arg.argumentExpression;
      if (value is NullLiteral) continue;
      final css = value is SimpleStringLiteral ? value.value.trim() : '';
      final String converted;
      switch (key) {
        case 'labelColor' ||
            'valueColor' ||
            'iconColor' ||
            'textColor' ||
            'includedColor' ||
            'excludedColor':
          final hex = _argb(css);
          if (hex == null) {
            throw FormatException(
              'Use a literal hexadecimal color for $key or omit it for the theme default.',
            );
          }
          converted = 'const .new(0x$hex)';
        case 'alignItems':
          converted = switch (css) {
            'start' || 'flex-start' => '.start',
            'end' || 'flex-end' => '.end',
            'center' => '.center',
            'stretch' => '.stretch',
            _ => throw const FormatException(
              'Use start, end, center or stretch for CheckListProps.alignItems.',
            ),
          };
        case 'justifyContent':
          converted = switch (css) {
            'start' || 'flex-start' => '.start',
            'end' || 'flex-end' => '.end',
            'center' => '.center',
            'space-between' => '.spaceBetween',
            'space-around' => '.spaceAround',
            'space-evenly' => '.spaceEvenly',
            _ => throw const FormatException(
              'Review SlotCounterRowProps.justifyContent. Use start, end, center, space-between, space-around or space-evenly.',
            ),
          };
        case 'padding' ||
            'gap' ||
            'itemGap' ||
            'listGap' ||
            'fontSize' ||
            'iconSize':
          final pixels = _pixels(css);
          if (pixels == null || (pixels == 0 && key.endsWith('Size'))) {
            throw FormatException(
              'Review $key. Use a positive pixel length for a size and a nonnegative pixel length for a gap or padding.',
            );
          }
          converted = pixels.toString();
        default:
          continue;
      }
      edits.add((start: value.offset, end: value.end, replacement: converted));
    }
  }

  void _decoration(Iterable<NamedArgument> args) {
    for (final arg in args) {
      final key = arg.name.lexeme;
      if (!const {'color', 'border', 'paddingCustom'}.contains(key)) continue;
      final value = arg.argumentExpression;
      final css = value is SimpleStringLiteral ? value.value.trim() : '';
      String? replacement;
      if (key == 'paddingCustom') {
        if (args.any((a) => a.name.lexeme == 'padding')) {
          throw const FormatException(
            'Choose one padding value for ArcaneDecoration.',
          );
        }
        edits.add((
          start: arg.name.offset,
          end: arg.name.end,
          replacement: 'padding',
        ));
        replacement = _padding(css, '', contextual: true);
      } else if (key == 'color') {
        final hex = _argb(css);
        if (hex != null) replacement = 'const .new(0x$hex)';
      } else {
        final parts = css.split(RegExp(r'\s+'));
        if (parts.length == 3 && const {'solid', 'dashed'}.contains(parts[1])) {
          final width = _pixels(parts[0]);
          final hex = _argb(parts[2]);
          final dashed = parts[1] == 'dashed';
          if (width != null && width > 0 && hex != null) {
            replacement =
                'const .all(width: $width, color: .new(0x$hex), dashed: $dashed)';
          }
        }
      }
      if (value is NullLiteral) continue;
      if (replacement == null) {
        throw FormatException(
          'Review ArcaneDecoration.$key. Use a hex color, a border such as "2px solid #abc" and pixel padding. Keep computed CSS in the web host.',
        );
      }
      edits.add((
        start: value.offset,
        end: value.end,
        replacement: replacement,
      ));
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    final method = node.methodName.element;
    if (method?.name == 'copyWith' &&
        method?.enclosingElement?.name == 'ArcaneDecoration' &&
        method?.library?.uri.toString() == _decorationUri) {
      _decoration(node.argumentList.arguments.whereType<NamedArgument>());
    }
    if (method?.name == 'copyWith' &&
        const {
          (
            'FeatureRowProps',
            'package:arcane_jaspr/core/props/check_list_props.dart',
          ),
          (
            'SpecRowProps',
            'package:arcane_jaspr/core/props/spec_row_props.dart',
          ),
        }.contains((
          method?.enclosingElement?.name,
          method?.library?.uri.toString(),
        ))) {
      _rowStyles(node.argumentList.arguments.whereType<NamedArgument>());
    }
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    super.visitInstanceCreationExpression(node);
    final name = node.constructorName;
    final element = name.element;
    final target = element?.enclosingElement.name;
    final uri = element?.library.uri.toString();
    final args = node.argumentList.arguments.whereType<NamedArgument>();
    final prefix = name.type.importPrefix?.name.lexeme;
    final ns = prefix == null ? '' : '$prefix.';
    if (target != null &&
        uri != null &&
        (uri.startsWith('package:arcane_jaspr/component/input/') ||
            uri.startsWith('package:arcane_jaspr/core/props/'))) {
      _migrateActions(node, target, edits);
    }
    if (target == 'ArcaneDecoration' && uri == _decorationUri) {
      _decoration(args);
      return;
    }
    if (target == 'Icon' &&
        uri == 'package:arcane_jaspr/component/support/icons.dart') {
      edits.add((
        start: name.type.end,
        end: name.end,
        replacement: '.catalogue',
      ));
      for (final arg in args.where((arg) => arg.name.lexeme == 'color')) {
        final value = arg.argumentExpression;
        final hex = value is SimpleStringLiteral
            ? _argb(value.value.trim())
            : null;
        if (hex == null && value is! NullLiteral) {
          throw const FormatException(
            'Use a hexadecimal Icon color or resolve the CSS color in the host.',
          );
        }
        edits.add((
          start: arg.name.offset,
          end: arg.name.end,
          replacement: 'tint',
        ));
        if (hex != null) {
          edits.add((
            start: value.offset,
            end: value.end,
            replacement: 'const .new(0x$hex)',
          ));
        }
      }
      return;
    }
    if (target == 'ToastData' &&
        uri == 'package:arcane_jaspr/component/dialog/toast_manager.dart') {
      _preserveDefault(node, 'ToastData', edits);
      return;
    }
    if (target == 'ArcaneThemeProvider' && uri == _providerUri) {
      final style = args
          .where((a) => a.name.lexeme == 'stylesheet')
          .firstOrNull;
      if (style == null) throw const FormatException(_themeHelp);
      final value = style.argumentExpression;
      final preset = _preset(value);
      if (preset == null) throw const FormatException(_themeHelp);
      edits.add((
        start: style.name.offset,
        end: style.name.end,
        replacement: 'theme',
      ));
      // Keep explicit widget library prefixes when replacing the stylesheet.
      final prefix = (value as InstanceCreationExpression)
          .constructorName
          .type
          .importPrefix
          ?.name
          .lexeme;
      final qualifier =
          prefix != null && (preset == 'ascii' || preset == 'minimalism')
          ? '$prefix.ArcaneTheme'
          : '';
      edits.add((
        start: value.offset,
        end: value.end,
        replacement: '$qualifier.$preset',
      ));
      return;
    }
    if ((target == 'ArcaneApp' || target == 'ArcaneWindow') &&
        uri == 'package:arcane_jaspr/component/support/app.dart') {
      throw FormatException(
        'Move $target to the web and native entry points. Import the matching adapter and '
        'use ArcaneApp(child: sharedScreen) in each host. Wrap the shared screen in '
        'Theme(data: ArcaneTheme.shadcn, child: home) or your chosen theme. '
        'Keep document metadata and CSS in the web host.',
      );
    }
    if (((target == 'Selector' &&
                uri == 'package:arcane_jaspr/component/input/selector.dart') ||
            (target == 'ArcaneCombobox' &&
                uri == 'package:arcane_jaspr/component/input/combobox.dart')) &&
        args.any(
          (arg) => const {'group', 'onChangedAction'}.contains(arg.name.lexeme),
        )) {
      throw FormatException(
        'Review $target. Keep browser interaction groups and actions in the web host. '
        'Use onChanged to update the shared value.',
      );
    }
    if (target == 'ArcaneAuthProvider' &&
        (uri == 'package:arcane_jaspr/provider/auth_provider_stub.dart' ||
            uri == 'package:arcane_jaspr/provider/auth_provider.dart')) {
      throw const FormatException(
        'Inject an AuthSource with source: in ArcaneAuthProvider. Pass the '
        'application router for redirects. Keep serverApiUrl and sign-in actions in the host.',
      );
    }
    if (target == 'AuthUser' &&
        uri == 'package:arcane_jaspr/service/auth_state.dart' &&
        args.any((arg) => arg.name.lexeme == 'idToken')) {
      throw const FormatException(
        'Keep idToken in the host. Pass only profile fields to AuthUser.',
      );
    }
    final suffix = name.name == null ? '' : '.${name.name!.name}';
    var replacement = rendererWidget('$target$suffix()', uri ?? '');
    // Direct widget imports and renderer inputs share the same typed style
    // conversions. Preserve the state encoded in named row constructors.
    final rowDefault = switch ((uri, target, suffix)) {
      (_specs, 'ArcaneSpecRow', '.highlight') => ('highlight', 'true'),
      (_checks, 'ArcaneFeatureRow', '.included') => ('included', 'true'),
      (_checks, 'ArcaneFeatureRow', '.excluded') => ('included', 'false'),
      _ => null,
    };
    if (rowDefault != null) {
      replacement = target;
      final start = node.argumentList.leftParenthesis.end;
      edits.add((
        start: start,
        end: start,
        replacement: '${rowDefault.$1}: ${rowDefault.$2}, ',
      ));
    } else if (suffix.isEmpty &&
        const {
          (_specs, 'ArcaneSpecRow'),
          (_checks, 'ArcaneFeatureRow'),
          (_checks, 'ArcaneCheckItem'),
          (_checks, 'ArcaneCheckList'),
          (_slots, 'ArcaneSlotCounterRow'),
          (_slots, 'ArcaneSlotCounterCard'),
          (_flexiCards, 'ArcaneFlexiCards'),
          (_flexiCards, 'ArcaneFlexiCardsSimple'),
        }.contains((uri, target))) {
      replacement = target;
    }
    if (replacement == 'ArcaneKbd' && suffix.isEmpty) {
      final inputs = args.where(
        (arg) => const {'keyText', 'keys'}.contains(arg.name.lexeme),
      );
      if (inputs.length != 1) {
        throw const FormatException(
          'Review KbdProps. Choose keyText for one key or keys for a combination.',
        );
      }
      final input = inputs.single;
      if (input.name.lexeme == 'keys') {
        final value = input.argumentExpression;
        if (value is! ListLiteral ||
            !value.elements.any((item) => item is Expression)) {
          throw const FormatException(
            'Review KbdProps.keys. Use a nonempty list literal or check the empty case before using ArcaneKbd.combo.',
          );
        }
        replacement = 'ArcaneKbd.combo';
      }
      // Named and positional arguments can be interleaved. Keep the original
      // evaluation order and any comments between the label and its value.
      for (final token in [input.name, input.colon]) {
        edits.add((start: token.offset, end: token.end, replacement: ''));
      }
    }
    if (replacement != null) {
      renamedTypes.add(name.type.name.offset);
      // Preserve type arguments between a class and a named constructor.
      final parts = replacement.split('.');
      if (name.type.typeArguments != null && parts.length == 2) {
        edits.add((
          start: name.type.name.offset,
          end: name.type.name.end,
          replacement: parts.first,
        ));
        edits.add((
          start: name.type.end,
          end: name.end,
          replacement: '.${parts.last}',
        ));
      } else {
        edits.add((
          start: name.type.name.offset,
          end: name.name == null ? name.type.name.end : name.end,
          replacement: replacement,
        ));
      }
      if (replacement == 'ArcaneFlexiCards' ||
          replacement == 'ArcaneFlexiCardsSimple') {
        for (final arg in args) {
          final key = arg.name.lexeme;
          if (!const {
            'gap',
            'minCardWidth',
            'widthPreLock',
            'widthPostLock',
            'heightPreLock',
            'heightPostLock',
          }.contains(key)) {
            continue;
          }
          final value = arg.argumentExpression;
          if (value is NullLiteral && key.endsWith('Lock')) continue;
          final css = value is SimpleStringLiteral ? value.value.trim() : '';
          final pixels = key == 'gap' && css == '1.5rem' ? 24.0 : _pixels(css);
          if (pixels == null || (key != 'gap' && pixels == 0)) {
            throw FormatException(
              'Review $target.$key. Use a positive pixel length for a card dimension or a nonnegative pixel gap.',
            );
          }
          edits.add((
            start: value.offset,
            end: value.end,
            replacement: pixels.toString(),
          ));
        }
      }
      if (replacement == 'ArcaneSlotCounterCard' &&
          args.any(
            (arg) => const {'styles', 'decoration'}.contains(arg.name.lexeme),
          )) {
        throw const FormatException(
          'Review SlotCounterCardProps styles and decoration. Use showBorder and showBackground or a styled Container.',
        );
      }
      if (replacement == 'ArcaneSpecRow' ||
          replacement == 'ArcaneSlotCounterRow' ||
          replacement == 'ArcaneSlotCounterCard' ||
          replacement == 'ArcaneCheckItem' ||
          replacement == 'ArcaneCheckList' ||
          replacement == 'ArcaneFeatureRow') {
        _rowStyles(args);
      }
      if (replacement == 'ArcaneSelectDialog') {
        final names = args.map((arg) => arg.name.lexeme).toSet();
        if (names.intersection(const {
          'group',
          'triggerId',
          'onSelectAction',
          'dropdownDirection',
          'maxDropdownHeight',
          'closeOnSelect',
        }).isNotEmpty) {
          throw const FormatException(
            'Review SelectProps. Keep popover geometry, DOM actions and trigger IDs in the web host. Manage closing in onSelect.',
          );
        }
        if (!names.contains('onToggle') ||
            !names.contains('onSelect') ||
            (names.contains('searchable') &&
                !names.contains('onSearchChange'))) {
          throw const FormatException(
            'Review SelectProps. Supply onToggle and onSelect. For search, provide onSearchChange and filteredOptions.',
          );
        }
      }
      if (replacement == 'ArcaneToastRegion' &&
          args.any((arg) => arg.name.lexeme == 'layer')) {
        throw const FormatException(
          'Review ToastContainerProps. Keep custom stacking layers in the web host.',
        );
      }
      final renames = switch (replacement) {
        'ArcaneDatePicker.controlled' => const {'calendarProps': 'calendar'},
        'ArcaneCalendar.controlled' => const {
          'displayMonth': 'month',
          'isDisabled': 'disabledDates',
        },
        'Row' || 'Column' => const {'gap': 'spacing'},
        'Wrap.gaps' => const {
          'mainAxisAlignment': 'alignment',
          'wrapAlignment': 'runAlignment',
        },
        'ArcaneDialog' => const {'content': 'children'},
        'ArcaneSelect' => const {'onChange': 'onChanged'},
        'ComboboxOption' => const {'searchKeywords': 'keywords'},
        _ => const <String, String>{},
      };
      for (final arg in args) {
        if (replacement == 'Wrap.gaps') _wrapAlignment(arg);
        final rename = renames[arg.name.lexeme];
        if (rename != null) {
          edits.add((
            start: arg.name.offset,
            end: arg.name.end,
            replacement: rename,
          ));
        }
      }
      // Retain differences in defaults even when the replacement compiles
      // without an explicit argument. Insert once to preserve argument order.
      final defaults = switch (replacement) {
        'Column' => {'crossAxisAlignment': '${ns}CrossAxisAlignment.stretch'},
        'Wrap.gaps' => const {'gap': '8'},
        'ArcaneSheet' => const {'position': '.right'},
        'ArcaneDisclosure' => const {'showTreeLines': 'false'},
        'ArcaneProgressBar' => const {'value': '0'},
        // Original renderers show the empty message independently of
        // suggestions. The shared control otherwise infers it from groups.
        'ArcaneCommand.controlled' => const {'filteredItems': 'const []'},
        'ArcanePagination' => const {
          // PaginationProps defaults to no numbers. A shared widget without
          // this argument would calculate its own list.
          'pageNumbers': 'const <int?>[]',
          'previousText': "'<-'",
          'nextText': "'->'",
        },
        _ => const <String, String>{},
      };
      final keys = args.map((arg) => arg.name.lexeme).toSet();
      final missing = [
        for (final entry in defaults.entries)
          if (!keys.contains(entry.key)) '${entry.key}: ${entry.value}',
      ];
      if (missing.isNotEmpty) {
        final start = node.argumentList.leftParenthesis.end;
        edits.add((
          start: start,
          end: start,
          replacement: node.argumentList.arguments.isEmpty
              ? missing.join(', ')
              : "${missing.join(', ')}, ",
        ));
      }
    }
    if (replacement == null && target != null && uri != null) {
      final hint = rendererGuidance(target, uri);
      if (hint != null) {
        const detail =
            'Replace the renderer call with shared screen code and review each argument.';
        throw FormatException('$target is a renderer input. $hint. $detail');
      }
    }
    if (target == 'Border' &&
        uri == 'package:arcane_jaspr/component/layout/flow.dart') {
      for (final arg in args.where((arg) => arg.name.lexeme == 'style')) {
        final expression = arg.argumentExpression;
        final value = expression is SimpleStringLiteral
            ? expression.value
            : null;
        if (value != 'solid' && value != 'dashed') {
          throw const FormatException(
            'Use a literal solid or dashed border. Keep other CSS border styles in the web host.',
          );
        }
        edits.add((
          start: arg.name.offset,
          end: arg.name.end,
          replacement: 'dashed',
        ));
        edits.add((
          start: expression.offset,
          end: expression.end,
          replacement: (value == 'dashed').toString(),
        ));
      }
    }
    final control =
        target == 'ControlConfig' &&
        uri == 'package:arcane_jaspr/theme/control_config.dart';
    final motion =
        target == 'MotionConfig' &&
        uri == 'package:arcane_jaspr/theme/motion_config.dart';
    if (control || motion) {
      for (final arg in args) {
        final expression = arg.argumentExpression;
        final value = expression is SimpleStringLiteral
            ? expression.value
            : null;
        final converted = value == null
            ? null
            : control
            ? _pixels(value.trim())?.toString()
            : _transition(value, ns);
        if (converted == null) {
          throw FormatException(
            control
                ? 'Use literal px values or zero in ControlConfig. Resolve relative units and computed sizes manually.'
                : 'Use a literal nonnegative ms or s duration and a standard easing or the Arcane bounce curve in MotionConfig. Keep custom CSS curves in the web host.',
          );
        }
        edits.add((
          start: expression.offset,
          end: expression.end,
          replacement: converted,
        ));
      }
      return;
    }
    if (target == 'FontConfig' &&
        uri == 'package:arcane_jaspr/theme/font_config.dart') {
      for (final arg in args) {
        final expression = arg.argumentExpression;
        if (expression is NullLiteral) continue;
        if (expression is! SimpleStringLiteral) {
          throw const FormatException(
            'Review computed font names before migration. Use one family per FontConfig role.',
          );
        }
        var family = expression.value.trim();
        if (family.length >= 2 &&
            (family.startsWith("'") || family.startsWith('"')) &&
            family.endsWith(family[0])) {
          family = family.substring(1, family.length - 1).trim();
        }
        if (family.isEmpty ||
            RegExp(r'''[,;{}"'()\\\x00-\x1f]''').hasMatch(family)) {
          throw const FormatException(
            'Use one family per FontConfig role. Keep CSS font stacks and URLs in the web host.',
          );
        }
        if (family != expression.value) {
          edits.add((
            start: expression.offset,
            end: expression.end,
            replacement: jsonEncode(family).replaceAll(r'$', r'\$'),
          ));
        }
      }
      return;
    }
    if (target == 'RadiusConfig' &&
        name.name?.name == 'uniform' &&
        uri == 'package:arcane_jaspr/theme/radius_config.dart') {
      final argument = node.argumentList.arguments.firstOrNull;
      if (argument is SimpleStringLiteral) {
        final pixels = _pixels(argument.value);
        if (pixels != null) {
          edits.add((
            start: argument.offset,
            end: argument.end,
            replacement: pixels.toString(),
          ));
        }
      }
      return;
    }
    if (target == 'ArcaneRangeSlider' &&
        uri == 'package:arcane_jaspr/component/input/slider.dart') {
      renamedTypes.add(name.type.name.offset);
      // The legacy wrapper delegates to this named constructor.
      edits.add((
        start: name.type.name.offset,
        end: name.type.name.end,
        replacement: 'ArcaneSlider.range',
      ));
      for (final arg in args) {
        final replacement = switch (arg.name.lexeme) {
          'showValues' => 'showValue',
          'onChanged' => 'onRangeChanged',
          _ => null,
        };
        if (replacement != null) {
          edits.add((
            start: arg.name.offset,
            end: arg.name.end,
            replacement: replacement,
          ));
        }
      }
      return;
    }
    if (target == 'IconButton' &&
        uri == 'package:arcane_jaspr/component/input/icon_button.dart') {
      final keys = args.map((arg) => arg.name.lexeme).toSet();
      if (keys.contains('tooltip') ||
          keys.contains('href') ||
          keys.contains('action')) {
        return;
      }
      renamedTypes.add(name.type.name.offset);
      edits.add((
        start: name.type.name.offset,
        end: name.type.name.end,
        replacement: 'Button',
      ));
      final defaults = [
        if (name.name == null && !keys.contains('variant'))
          'variant: ${ns}ButtonVariant.ghost',
        if (!keys.contains('size')) 'size: ${ns}ButtonSize.icon',
      ];
      if (defaults.isNotEmpty) {
        final at = node.argumentList.leftParenthesis.end;
        edits.add((
          start: at,
          end: at,
          replacement: "${defaults.join(', ')}, ",
        ));
      }
      return;
    }
    final text =
        (target == 'Text' || target == 'TextSpan') &&
        uri == 'package:arcane_jaspr/component/typography/text.dart';
    final statRow =
        replacement == 'StatCardRow' ||
        (target == 'StatCardRow' &&
            uri == 'package:arcane_jaspr/component/card/stat_card.dart');
    final cta =
        replacement == 'CtaCard' ||
        (target == 'CtaCard' &&
            uri == 'package:arcane_jaspr/component/card/cta_card.dart');
    final card =
        replacement == 'Card' ||
        (target == 'Card' &&
            uri == 'package:arcane_jaspr/component/card/card.dart');
    final cardAccent =
        replacement == 'FeatureCard.accented' ||
        replacement == 'FeatureCard' ||
        replacement == 'TestimonialCard' ||
        cta ||
        (target == 'TestimonialCard' &&
            uri ==
                'package:arcane_jaspr/component/card/testimonial_card.dart') ||
        (target == 'FeatureCard' &&
            uri == 'package:arcane_jaspr/component/card/feature_card.dart');
    final skeleton =
        replacement == 'ArcaneSkeleton' ||
        ((target == 'ArcaneSkeleton' || target == 'ArcaneSkeletonText') &&
            uri == 'package:arcane_jaspr/component/view/skeleton.dart');
    final separator =
        replacement == 'ArcaneSeparator' ||
        (target == 'ArcaneSeparator' &&
            uri == 'package:arcane_jaspr/component/view/separator.dart');
    final avatar =
        replacement == 'ArcaneAvatar' ||
        ((target == 'ArcaneAvatar' || target == 'ArcaneAvatarBadge') &&
            uri == 'package:arcane_jaspr/component/view/avatar.dart');
    final spinner =
        replacement == 'ArcaneLoadingSpinner' ||
        ((target == 'ArcaneSpinner' &&
                uri == 'package:arcane_jaspr/component/view/spinner.dart') ||
            (target == 'ArcaneLoadingSpinner' &&
                uri ==
                    'package:arcane_jaspr/component/view/progress_bar.dart'));
    final progress =
        replacement == 'ArcaneProgressBar' ||
        replacement == 'ArcaneCircularProgress' ||
        spinner ||
        (target == 'ArcaneProgressBar' || target == 'ArcaneCircularProgress') &&
            uri == 'package:arcane_jaspr/component/view/progress_bar.dart';
    final radio =
        replacement == 'ArcaneRadioGroup' ||
        (target == 'ArcaneRadioGroup' &&
            uri == 'package:arcane_jaspr/component/input/radio_group.dart');
    final gapInPixels =
        radio ||
        statRow ||
        replacement == 'ArcaneDisclosureGroup' ||
        (target == 'ArcaneDisclosureGroup' &&
            uri ==
                'package:arcane_jaspr/component/interactive/disclosure.dart');
    final carousel =
        (const {
              'CardCarousel',
              'ArcaneNavigableCarousel',
              'ArcaneHeroCarousel',
            }.contains(target) &&
            uri ==
                'package:arcane_jaspr/component/collection/card_carousel.dart') ||
        (const {
              'ArcaneInfiniteCarousel',
              'ArcaneCarouselSection',
            }.contains(target) &&
            uri ==
                'package:arcane_jaspr/component/collection/infinite_carousel.dart');
    final section = carousel && target == 'ArcaneCarouselSection';
    if (section) _preserveDefault(node, 'ArcaneCarouselSection', edits);
    if (carousel &&
        target == 'ArcaneInfiniteCarousel' &&
        name.name?.name == 'withClass') {
      throw const FormatException(
        'Use ArcaneInfiniteCarousel with a stable Key. Move trackClass to the '
        'Jaspr ArcaneApp.carouselTrackClasses map under that key. Use '
        'animationDuration for movement so the host can pause the track.',
      );
    }
    if (replacement == 'ArcaneDrawer' ||
        (target == 'ArcaneDrawer' &&
            uri == 'package:arcane_jaspr/component/layout/drawer.dart')) {
      _checkDrawerLengths(args);
      return;
    }
    final accordion =
        replacement == 'ArcaneAccordion.indexed' ||
        replacement == 'ArcaneAccordionItem' ||
        ((target == 'ArcaneAccordion' || target == 'ArcaneAccordionItem') &&
            uri == 'package:arcane_jaspr/component/interactive/accordion.dart');
    final sheet =
        replacement == 'ArcaneSheet' ||
        (target == 'ArcaneSheet' &&
            uri == 'package:arcane_jaspr/component/layout/sheet.dart');
    final rail =
        replacement == 'ArcaneScrollRail' ||
        replacement == 'ArcaneScrollRailLayout' ||
        ((target == 'ArcaneScrollRail' || target == 'ArcaneScrollRailLayout') &&
            uri == 'package:arcane_jaspr/component/layout/scroll_rail.dart');
    final scroll =
        replacement == 'ArcaneScrollArea' ||
        replacement == 'ArcaneVirtualScroll' ||
        ((target == 'ArcaneScrollArea' || target == 'ArcaneVirtualScroll') &&
            uri == 'package:arcane_jaspr/component/layout/scroll_area.dart');
    final badge =
        replacement == 'ArcaneStatusBadge' ||
        (target == 'ArcaneStatusBadge' &&
            uri == 'package:arcane_jaspr/component/feedback/status_badge.dart');
    final navigation =
        target == 'ArcaneNavDropdown' &&
        uri == 'package:arcane_jaspr/component/navigation/nav_dropdown.dart';
    final chart =
        replacement == 'ArcaneChart' ||
        (target == 'ArcaneChart' &&
            uri == 'package:arcane_jaspr/component/data/chart.dart');
    final area =
        replacement == 'TextArea' ||
        (target == 'TextArea' &&
            uri == 'package:arcane_jaspr/component/input/text_input.dart');
    final field =
        target == 'ArcaneFormField' &&
        uri == 'package:arcane_jaspr/component/form/form_field.dart';
    if (area) {
      final limits = <String, double>{};
      for (final arg in args) {
        final key = arg.name.lexeme;
        if (!const {
          'minWidth',
          'minHeight',
          'maxWidth',
          'maxHeight',
        }.contains(key)) {
          continue;
        }
        final value = arg.argumentExpression;
        if (value is NullLiteral) continue;
        final pixels = value is SimpleStringLiteral
            ? _pixels(value.value.trim())
            : null;
        if (pixels == null || (pixels == 0 && key.startsWith('max'))) {
          throw FormatException(
            'Review TextArea.$key. Use a pixel length with a positive maximum. Resolve relative dimensions in the host.',
          );
        }
        limits[key] = pixels;
        edits.add((
          start: value.offset,
          end: value.end,
          replacement: pixels.toString(),
        ));
      }
      for (final axis in const ['Width', 'Height']) {
        if ((limits['min$axis'] ?? 0) >
            (limits['max$axis'] ?? double.infinity)) {
          throw FormatException('TextArea.min$axis cannot exceed max$axis.');
        }
      }
      return;
    }
    if (!card &&
        !gapInPixels &&
        !cardAccent &&
        !skeleton &&
        !separator &&
        !avatar &&
        !text &&
        !progress &&
        !carousel &&
        !sheet &&
        !accordion &&
        !rail &&
        !scroll &&
        !badge &&
        !navigation &&
        !chart &&
        !field) {
      return;
    }
    if (text && args.any((arg) => arg.name.lexeme == 'style')) return;
    for (final arg in args) {
      final key = arg.name.lexeme;
      final value = arg.argumentExpression;
      if (section &&
          key == 'backgroundColor' &&
          value is SimpleStringLiteral &&
          value.value.trim() == 'var(--card)') {
        edits.add((start: value.offset, end: value.end, replacement: 'null'));
        continue;
      }
      if (chart && key == 'color') {
        final css = value is SimpleStringLiteral ? value.value.trim() : '';
        final argb = _argb(css);
        if (css != 'var(--primary)' && argb == null) {
          throw const FormatException(
            'Use a hexadecimal chart color or var(--primary). Resolve other CSS colors in the web host.',
          );
        }
        edits.add((
          start: value.offset,
          end: value.end,
          replacement: argb == null ? 'null' : 'const ${ns}Color(0x$argb)',
        ));
        continue;
      }
      if (sheet && key == 'maxWidth') {
        if (value is NullLiteral) {
          edits.add((
            start: value.offset,
            end: value.end,
            replacement: 'double.infinity',
          ));
          continue;
        }
        final pixels = value is SimpleStringLiteral
            ? _pixels(value.value.trim())
            : null;
        if (pixels == null || pixels <= 0) {
          throw const FormatException(
            'Use a positive literal pixel width for ArcaneSheet.maxWidth. Resolve relative or computed CSS sizes in the host.',
          );
        }
        edits.add((
          start: value.offset,
          end: value.end,
          replacement: pixels.toString(),
        ));
        continue;
      }
      if (card && key == 'borderRadius') {
        final member = switch (value) {
          PrefixedIdentifier() => value.identifier.element,
          PropertyAccess() => value.propertyName.element,
          _ => null,
        };
        if (member?.library?.uri.toString() ==
                'package:arcane_jaspr/util/style_types/borders.dart' &&
            member?.enclosingElement?.name == 'Radius') {
          const radii = {'none': '0', 'xs': '4', 'sm': '6', 'md': '8'};
          final radius = radii[member?.name];
          if (radius != null) {
            edits.add((
              start: value.offset,
              end: value.end,
              replacement: radius,
            ));
          }
        }
      }
      if (value is! SimpleStringLiteral) continue;
      if (skeleton && key == 'width' && value.value.endsWith('%')) {
        final percent = double.tryParse(
          value.value.substring(0, value.value.length - 1),
        );
        if (percent == null || !(percent > 0 && percent <= 100)) continue;
        if (args.any(
          (a) =>
              a.name.lexeme == 'shape' &&
              !const {
                'rectangle',
                'text',
              }.contains(a.argumentExpression.toSource().split('.').last),
        )) {
          continue;
        }
        edits.add((
          start: arg.offset,
          end: arg.end,
          replacement: 'widthFactor: ${percent / 100}',
        ));
      } else if ((carousel || rail || scroll) && key == 'padding') {
        final css = value.value.trim();
        final padding = _padding(css, ns, section: section);
        if (section && padding == null) {
          throw const FormatException(
            'Check ArcaneCarouselSection.padding. The web section appends a horizontal zero. Resolve relative lengths in the host.',
          );
        }
        if (padding != null) {
          edits.add((
            start: value.offset,
            end: value.end,
            replacement: padding,
          ));
        }
      } else if ((skeleton &&
              const {'width', 'height', 'lineHeight'}.contains(key)) ||
          (rail &&
              const {
                'width',
                'railWidth',
                'topOffset',
                'bottomOffset',
                'headerHeight',
              }.contains(key)) ||
          (carousel && (key == 'height' || key == 'gap')) ||
          (navigation && key == 'width') ||
          (field && key == 'labelWidth') ||
          (gapInPixels && key == 'gap') ||
          (cta && key == 'height') ||
          (scroll &&
              const {
                'height',
                'width',
                'maxWidth',
                'maxHeight',
                'scrollbarSize',
              }.contains(key)) ||
          (progress && (key == 'size' || key == 'strokeWidth'))) {
        final length = _pixels(value.value);
        if (length == null ||
            (length == 0 &&
                !gapInPixels &&
                !cta &&
                !(rail && key.endsWith('Offset')) &&
                !(rail && key == 'headerHeight'))) {
          continue;
        }
        edits.add((
          start: value.offset,
          end: value.end,
          replacement: length.toString(),
        ));
      } else if ((rail &&
              const {
                'background',
                'railBackground',
                'contentBackground',
              }.contains(key)) ||
          ((carousel || card) && key == 'backgroundColor') ||
          (cardAccent && key == 'accentColor') ||
          (accordion &&
              (key == 'accentColor' || key == 'defaultAccentColor')) ||
          (badge &&
              const {
                'accentColor',
                'borderColor',
                'background',
                'labelColor',
              }.contains(key)) ||
          (avatar &&
              const {'borderColor', 'statusColor', 'color'}.contains(key)) ||
          ((separator || spinner) && key == 'color') ||
          (text && key == 'colorCustom') ||
          (scroll && (key == 'thumbColor' || key == 'trackColor')) ||
          (progress &&
              const {
                'trackColor',
                'indicatorColor',
                'fillColor',
              }.contains(key))) {
        final argb = _argb(value.value);
        if (argb == null) continue;
        edits.add((
          start: arg.offset,
          end: arg.end,
          replacement: text
              ? 'style: const ${ns}TextStyle(color: ${ns}Color(0x$argb))'
              : '$key: const ${ns}Color(0x$argb)',
        ));
      }
    }
  }
}

// Successful analysis alone cannot detect a local class shadowing a rename.
class _TypeBindings extends RecursiveAstVisitor<void> {
  final Map<int, String> pending = {};

  final Map<String, Element> exports;

  _TypeBindings(List<_Edit> edits, Set<int> uses, this.exports) {
    var shift = 0;
    for (final edit in edits.reversed) {
      if (uses.contains(edit.start) && edit.start != edit.end) {
        // A named constructor edit may replace both class and suffix.
        pending[edit.start + shift] = edit.replacement.split('.').first;
      }
      shift += edit.replacement.length - (edit.end - edit.start);
    }
  }

  void _check(int offset, Element? element) {
    if (element != null && element == exports[pending[offset]]) {
      pending.remove(offset);
    }
  }

  @override
  void visitNamedType(NamedType node) {
    _check(node.name.offset, node.element);
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) =>
      _check(node.offset, node.element);
}

/// Keep relative imports and project-specific dependencies in the preview.
Set<String> _resolvedPackages(String path) {
  var directory = File(path).parent;
  while (true) {
    final config = File(
      p.join(directory.path, '.dart_tool', 'package_config.json'),
    );
    if (config.existsSync()) {
      final data = jsonDecode(config.readAsStringSync());
      return {
        for (final item in data['packages'] as List) item['name'] as String,
      };
    }
    if (directory.path == directory.parent.path) return {};
    directory = directory.parent;
  }
}

const _shared = 'package:arcane_ui/arcane_ui.dart';

class _MigrationFile {
  final File input;
  final String original;
  final edits = <_Edit>[];
  final renamedTypes = <int>{};
  final legacyImports = <ImportDirective>[];
  var usesMinimalism = false;
  late String proposed = original;

  _MigrationFile(this.input) : original = input.readAsStringSync();

  void scan() {
    final unit = parseString(content: original, path: input.path).unit;
    const minimalism =
        'package:arcane_jaspr_minimalism/arcane_jaspr_minimalism.dart';
    bool plain(ImportDirective node) =>
        node.prefix == null &&
        node.combinators.isEmpty &&
        node.configurations.isEmpty;
    var hasShared = unit.directives.whereType<ImportDirective>().any(
      (node) => plain(node) && node.uri.stringValue == _shared,
    );
    for (final node in unit.directives.whereType<NamespaceDirective>()) {
      for (final ref in [
        node.uri,
        ...node.configurations.map((config) => config.uri),
      ]) {
        final uri = ref.stringValue ?? '';
        if (node.configurations.isEmpty &&
            (uri == 'package:arcane_jaspr/arcane_jaspr.dart' ||
                uri == 'package:arcane_jaspr/flutter.dart' ||
                componentAliases.containsKey(uri) ||
                (node is ImportDirective &&
                    (_components.contains(uri) || isRendererLibrary(uri))) ||
                uri == _providerUri ||
                uri == 'package:arcane_jaspr/util/arcane.dart' ||
                uri == 'package:arcane_jaspr/theme/motion_config.dart' ||
                uri == 'package:arcane_jaspr/util/style_types/effects.dart' ||
                uri == 'package:arcane_jaspr/util/style_types/colors.dart' ||
                uri == 'package:arcane_jaspr/util/style_types/borders.dart' ||
                uri == 'package:arcane_jaspr/util/style_types/layout.dart' ||
                uri == 'package:arcane_jaspr/util/style_types/spacing.dart' ||
                uri ==
                    'package:arcane_jaspr/util/style_types/arcane_style_data.dart' ||
                uri == 'package:arcane_jaspr/util/content/reading_time.dart' ||
                uri == 'package:arcane_jaspr/util/auth/password_policy.dart' ||
                uri == 'package:arcane_jaspr/util/appearance/colors.dart' ||
                uri ==
                    'package:arcane_jaspr/util/style_types/arcane_color.dart' ||
                uri == 'package:arcane_jaspr/util/style_types/index.dart' ||
                uri == 'package:arcane_jaspr/component/support/icons.dart' ||
                uri == _decorationUri ||
                _themeImports.containsKey(uri))) {
          if (uri == minimalism) usesMinimalism = true;
          final stylesheet = _themeImports[uri];
          if (stylesheet != null) {
            for (final show in node.combinators.whereType<ShowCombinator>()) {
              for (final name in show.shownNames.where(
                (n) => n.name == stylesheet,
              )) {
                edits.add((
                  start: name.offset,
                  end: name.end,
                  replacement: 'ArcaneTheme',
                ));
              }
            }
          }
          if (node is ImportDirective &&
              (uri == 'package:arcane_jaspr/arcane_jaspr.dart' ||
                  _components.contains(uri))) {
            legacyImports.add(node);
          }
          if (node is ImportDirective && hasShared && plain(node)) {
            edits.add((start: node.offset, end: node.end, replacement: ''));
          } else {
            edits.add((
              start: ref.offset,
              end: ref.end,
              replacement: "'$_shared'",
            ));
            if (node is ImportDirective && plain(node)) hasShared = true;
          }
        } else if (_hostOnly.hasMatch(uri)) {
          throw FormatException(
            'Move $uri behind a platform slot or service before migrating.',
          );
        }
      }
    }
  }

  void apply(List<_Edit> changes) {
    // A default may be inserted where a renamed argument starts.
    // Apply the replacement before the insertion at that offset.
    changes.sort(
      (a, b) => a.start == b.start
          ? b.end.compareTo(a.end)
          : b.start.compareTo(a.start),
    );
    for (final edit in changes) {
      proposed = proposed.replaceRange(edit.start, edit.end, edit.replacement);
    }
  }

  Future<void> validate(ResolvedUnitResult result) async {
    // A missing name in an export is only a warning, but rewriting the
    // export would silently remove the API for callers outside this folder.
    final exports = result.unit.directives.whereType<ExportDirective>();
    final errors = result.diagnostics.where(
      (d) =>
          d.severity.name == 'error' ||
          (d.diagnosticCode.lowerCaseName == 'undefined_shown_name' &&
              exports.any((e) => d.offset >= e.offset && d.offset < e.end)),
    );
    if (errors.isNotEmpty) {
      for (final error in errors) {
        final location = result.lineInfo.getLocation(error.offset);
        stderr.writeln(
          '${input.path}:${location.lineNumber}:${location.columnNumber} ${error.message}',
        );
      }
      if (errors.any(
        (error) =>
            error.message.contains("'stylesheet'") ||
            error.message.contains("'stylesheetOrNull'") ||
            error.message.contains("'ArcaneThemeProvider'"),
      )) {
        throw const FormatException(_themeHelp);
      }
      final queueUse = RegExp(
        r'\b(?:ArcaneSonner|toast|ToastManager\s*\.\s*instance|ArcaneToast\s*\.\s*container)\b',
      );
      if (errors.any((error) {
        final line = result.lineInfo.getLocation(error.offset).lineNumber;
        final start = result.lineInfo.getOffsetOfLine(line - 1);
        final end = proposed.indexOf('\n', start);
        return queueUse.hasMatch(
          proposed.substring(start, end < 0 ? null : end),
        );
      })) {
        throw const FormatException(
          'Create a ToastManager in screen state, pass it to ArcaneSonner(manager: notices) '
          'and call notices.info or another instance method. Dispose the manager '
          'with the screen. Keep web-specific stacking options in a web slot.',
        );
      }
      if (usesMinimalism &&
          errors.any(
            (error) =>
                error.message.contains('MinimalismStylesheet') ||
                error.message.contains("'classes'"),
          )) {
        throw const FormatException(
          'Keep MinimalismStylesheet and CSS classes in the web host. '
          'Use ArcaneTheme.minimalism in shared screens and move custom CSS into a web slot.',
        );
      }
      throw const FormatException(
        'Resolve unsupported constructors or styles using portable tokens. Keep DOM or CSS in a web slot. Check local imports in the destination app.',
      );
    }
    if (renamedTypes.isNotEmpty) {
      final destination = await result.session.getLibraryByUri(_shared);
      if (destination is! LibraryElementResult) {
        throw const FormatException(
          'Resolve the arcane_ui import before migrating types.',
        );
      }
      final bindings = _TypeBindings(
        edits,
        renamedTypes,
        destination.element.exportNamespace.definedNames2,
      );
      result.unit.accept(bindings);
      if (bindings.pending.isNotEmpty) {
        throw FormatException(
          'Use an import prefix to resolve ${bindings.pending.values.first} from arcane_ui.',
        );
      }
    }
  }
}

enum _MigrationPass { source, preview, previewWithoutSource }

/// Resolve every file against the same snapshot. An import can refer to
/// another converted file, including through a barrel export or a part.
Future<void> _analyzeMigration(
  Map<String, _MigrationFile> files, {
  required String directory,
  required _MigrationPass pass,
}) async {
  final fs = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE);
  String path(String name) => p.join(directory, name);
  for (final entry in files.entries) {
    fs.setOverlay(
      path(entry.key),
      content: entry.value.proposed,
      modificationStamp: 1,
    );
  }
  final analysis = AnalysisContextCollection(
    includedPaths: [files.length == 1 ? path(files.keys.single) : directory],
    resourceProvider: fs,
  );
  try {
    Future<ResolvedUnitResult> resolve(String name) async {
      final file = path(name);
      final result = await analysis
          .contextFor(file)
          .currentSession
          .getResolvedUnit(file);
      if (result is! ResolvedUnitResult) {
        throw StateError('Cannot resolve ${files[name]!.input.path}');
      }
      return result;
    }

    if (pass == _MigrationPass.previewWithoutSource) {
      // An installed CLI may only have the shared package. Preserve legacy
      // defaults for calls resolved through original imports in that case.
      final changed = <String, String>{};
      for (final entry in files.entries) {
        final file = entry.value;
        if (file.legacyImports.isEmpty) continue;
        final preview = _PreviewCalls(file.legacyImports);
        (await resolve(entry.key)).unit.accept(preview);
        if (preview.edits.isEmpty) continue;
        file.apply(preview.edits);
        changed[path(entry.key)] = file.proposed;
      }
      for (final MapEntry(key: location, value: content) in changed.entries) {
        fs.setOverlay(location, content: content, modificationStamp: 2);
        analysis.contextFor(location).changeFile(location);
      }
      for (final context in analysis.contexts) {
        await context.applyPendingFileChanges();
      }
    }
    for (final entry in files.entries) {
      final file = entry.value;
      try {
        final result = await resolve(entry.key);
        if (pass == _MigrationPass.source) {
          result.unit.accept(_ConstructorEdits(file.edits, file.renamedTypes));
          file.apply(file.edits);
        } else {
          await file.validate(result);
        }
      } on FormatException catch (error) {
        throw FormatException('${file.input.path}: ${error.message}');
      }
    }
  } finally {
    await analysis.dispose();
  }
}

Iterable<File> _migrationFiles(Directory directory) sync* {
  for (final item in directory.listSync(followLinks: false)) {
    final name = p.basename(item.path);
    if (name.startsWith('.')) continue;
    if (item is Directory) {
      if (name == 'build' ||
          File(p.join(item.path, 'pubspec.yaml')).existsSync()) {
        continue;
      }
      yield* _migrationFiles(item);
    } else if (item is File && name.endsWith('.dart')) {
      yield item;
    }
  }
}

void _writeMigration(Iterable<_MigrationFile> files) {
  // Consumers matter too. A concurrent edit there can invalidate analysis.
  for (final file in files) {
    if (file.original != file.input.readAsStringSync()) {
      throw StateError('File changed during migration: ${file.input.path}');
    }
  }
  final written = <_MigrationFile>[];
  try {
    for (final file in files) {
      if (file.original == file.proposed) continue;
      file.input.writeAsStringSync(file.proposed);
      written.add(file);
    }
  } on FileSystemException {
    for (final file in written.reversed) {
      if (file.input.readAsStringSync() == file.proposed) {
        file.input.writeAsStringSync(file.original);
      }
    }
    rethrow;
  }
}

/// Verify the complete proposal, including unchanged consumers, before writing.
Future<void> migrate(
  String root,
  FileSystemEntity target, {
  bool write = false,
}) async {
  final directory = target is Directory;
  final candidates = directory
      ? _migrationFiles(target).toList()
      : [target as File];
  candidates.sort((a, b) => a.path.compareTo(b.path));
  final base = p.normalize(
    directory ? target.absolute.path : target.parent.absolute.path,
  );
  final files = <String, _MigrationFile>{};
  for (final candidate in candidates) {
    final file = _MigrationFile(candidate);
    if (directory &&
        file.original.startsWith('// GENERATED CODE - DO NOT MODIFY BY HAND')) {
      continue;
    }
    try {
      file.scan();
    } on FormatException catch (error) {
      throw FormatException('${candidate.path}: ${error.message}');
    }
    files[p.relative(candidate.absolute.path, from: base)] = file;
  }
  if (!files.values.any((file) => file.edits.isNotEmpty)) {
    stdout.writeln('No supported imports to change.');
    return;
  }

  final packages = _resolvedPackages(files.values.first.input.absolute.path);
  final destination = packages.contains('arcane_ui')
      ? base
      : p.join(root, 'packages/arcane_ui/lib', 'migration_preview');
  if (!packages.contains('arcane_ui') &&
      !_resolvedPackages(destination).contains('arcane_ui')) {
    throw StateError(
      'Add arcane_ui to the project and run dart pub get before migrating.',
    );
  }
  final source = packages.contains('arcane_jaspr')
      ? base
      : p.join(root, 'lib', 'migration_source');
  final canResolveSource =
      packages.contains('arcane_jaspr') ||
      _resolvedPackages(source).contains('arcane_jaspr');
  if (canResolveSource) {
    await _analyzeMigration(
      files,
      directory: source,
      pass: _MigrationPass.source,
    );
  } else {
    for (final file in files.values) {
      file.apply(file.edits);
    }
  }
  await _analyzeMigration(
    files,
    directory: destination,
    pass: canResolveSource
        ? _MigrationPass.preview
        : _MigrationPass.previewWithoutSource,
  );
  if (write) {
    _writeMigration(files.values);
  } else {
    for (final file in files.values) {
      if (file.proposed == file.original) continue;
      if (directory) stdout.writeln('// ${file.input.path}');
      stdout.write(file.proposed);
      if (directory && !file.proposed.endsWith('\n')) stdout.writeln();
    }
  }
}
