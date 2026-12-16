import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/decoration/arcane_decoration.dart';
import 'package:arcane_jaspr/core/rendering/base/style_layering.dart';
import 'package:arcane_jaspr/core/interaction/interaction_attrs.dart';
import 'package:arcane_jaspr/core/theme_provider.dart';

/// Shared structural base for themed button renderers.
///
/// Factors the identical build logic shared by every theme's button renderer
/// (children assembly, loading/disabled handling, the href-vs-button branch,
/// interaction wiring and the loading spinner) into one place. A concrete
/// theme renderer only supplies the value-producing members below: the root
/// CSS class and the base/variant/size style maps.
///
/// This base lives in core and depends only on core props and interaction
/// helpers; it must never depend on a theme package.
abstract class ButtonRenderBase extends StatelessComponent {
  const ButtonRenderBase(this.props, {super.key});

  final ButtonProps props;

  /// CSS class applied to the root element (e.g. `'arcane-button'`).
  String get cssClass;

  /// Base layout styles for the control; receives the resolved disabled flag.
  Map<String, String> baseStyles(bool isDisabled);

  /// Variant-specific visual styles (colors, borders, shadows).
  Map<String, String> variantStyles(ButtonVariant variant);

  /// Size-specific dimension styles.
  Map<String, String> sizeStyles(ButtonSize size);

  /// Per-instance decoration overrides. Default: none. A theme overrides this
  /// to translate an [ArcaneDecoration] (elevation intent, theme-specific
  /// fields) into its own CSS. Fields a theme does not implement are ignored.
  Map<String, String> decorationStyles(ArcaneDecoration? decoration) =>
      const <String, String>{};

  /// Non-interactive decoration inside the native surface.
  Component? get ornament => null;

  @override
  Component build(BuildContext context) {
    final bool isDisabled = props.disabled || props.loading;

    final Map<String, String> allStyles = layerStyles(
      <String, String>{
        ...baseStyles(isDisabled),
        ...variantStyles(props.variant),
        ...sizeStyles(props.size),
        if (props.fullWidth) 'width': '100%',
        if (props.truncate) ...<String, String>{
          'min-width': '0',
          'max-width': '100%',
        },
      },
      <Map<String, String>?>[
        props.decoration?.universalStyles(),
        decorationStyles(props.decoration),
        props.styles?.toMap(),
      ],
    );

    final List<Component> children = <Component>[?ornament];

    if (props.loading) {
      children.add(
        context.renderers.loadingSpinner(
          const LoadingSpinnerProps(size: '1rem', color: 'currentColor'),
        ),
      );
    } else if (props.icon != null &&
        props.iconPosition == ButtonIconPosition.leading) {
      children.add(_semanticIcon());
    }

    if (props.label != null) {
      children.add(
        props.truncate
            // A bare text node cannot be cut, so the label gets a span that
            // can shrink. A native title, not the runtime's tooltip wrapper,
            // keeps the span in the button's flex row.
            ? dom.span(
                attributes: <String, String>{
                  'title': props.label!,
                  'data-no-tooltip': '',
                },
                styles: const dom.Styles(
                  raw: <String, String>{
                    'min-width': '0',
                    'overflow': 'hidden',
                    'text-overflow': 'ellipsis',
                    'white-space': 'nowrap',
                  },
                ),
                <Component>[Component.text(props.label!)],
              )
            : Component.text(props.label!),
      );
    }

    if (!props.loading &&
        props.icon != null &&
        props.iconPosition == ButtonIconPosition.trailing) {
      children.add(_semanticIcon());
    }

    final Map<String, String> baseAttributes = <String, String>{
      'data-state': props.loading ? 'loading' : 'idle',
      'data-disabled': '$isDisabled',
      'data-variant': props.variant.name,
      'data-size': props.size.name,
      if (props.decoration != null || props.styles != null)
        'data-arcane-decorated': '',
      ...?props.attributes,
    };
    final Map<String, String> actionAttrs = isDisabled
        ? const <String, String>{}
        : interactionAttrs(props.action);

    if (props.href != null) {
      return Component.element(
        tag: 'a',
        id: props.id,
        classes: cssClass,
        attributes: <String, String>{
          if (!isDisabled) 'href': props.href!,
          ...baseAttributes,
          ...actionAttrs,
          if (isDisabled) 'aria-disabled': 'true',
          if (isDisabled) 'role': 'link',
          if (isDisabled) 'tabindex': '-1',
        },
        styles: dom.Styles(
          raw: <String, String>{'text-decoration': 'none', ...allStyles},
        ),
        events: <String, EventCallback>{
          if (props.onPressed != null)
            'click': (event) {
              if (!isDisabled) {
                props.onPressed!();
              }
            },
        },
        children: children,
      );
    }

    return dom.button(
      id: props.id,
      classes: cssClass,
      attributes: <String, String>{
        if (isDisabled) 'disabled': 'true',
        ...baseAttributes,
        'type': props.type.value,
        ...actionAttrs,
      },
      styles: dom.Styles(raw: allStyles),
      events: <String, EventCallback>{
        'click': (event) {
          if (!isDisabled && props.onPressed != null) {
            props.onPressed!();
          }
        },
      },
      children,
    );
  }

  // A flex box centres the glyph; as an inline box it would sit on the text baseline, off-centre.
  Component _semanticIcon() => dom.span(
    attributes: <String, String>{
      'data-arcane-semantic-icon': props.iconPosition.name,
    },
    styles: const dom.Styles(
      raw: <String, String>{'display': 'inline-flex', 'align-items': 'center'},
    ),
    <Component>[props.icon!],
  );
}
