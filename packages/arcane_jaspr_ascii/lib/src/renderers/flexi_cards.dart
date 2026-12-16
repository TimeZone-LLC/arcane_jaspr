import 'package:arcane_jaspr/core/props/flexi_cards_props.dart';
import 'package:arcane_jaspr_ascii/src/art.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

class AsciiFlexiCards extends StatelessComponent {
  final FlexiCardsProps props;

  const AsciiFlexiCards(this.props, {super.key});

  @override
  Component build(BuildContext context) => dom.div(
    classes: 'ascii-flexi-cards',
    styles: dom.Styles(
      raw: {
        'gap': props.gap,
        '--card-min': props.minCardWidth,
        '--closed': '${props.collapsedFlex}',
        '--open': '${props.expandedFlex}',
        '--duration': '${props.transitionDuration}ms',
        '--width-rest': ?props.widthPreLock,
        '--width-active': ?props.widthPostLock,
        '--height-rest': ?props.heightPreLock,
        '--height-active': ?props.heightPostLock,
      },
    ),
    [for (final item in props.items) _card(item)],
  );
}

class AsciiFlexiCardsSimple extends StatelessComponent {
  final FlexiCardsSimpleProps props;

  const AsciiFlexiCardsSimple(this.props, {super.key});

  @override
  Component build(BuildContext context) => dom.div(
    classes: 'ascii-flexi-cards-simple',
    styles: dom.Styles(raw: {'gap': props.gap}),
    [for (final item in props.items) _card(item, simple: true)],
  );
}

Component _card(FlexiCardItem item, {bool simple = false}) {
  final label = [Component.text(item.shortText)];
  final events = <String, EventCallback>{
    if (item.onTap != null) 'click': (_) => item.onTap!(),
  };
  // Stretch the title's native control across the card while keeping any
  // controls in the header and footer separate and keyboard accessible.
  return dom.div(
    classes: simple ? 'ascii-flexi-card-simple' : 'ascii-flexi-card',
    attributes: const {'data-arcane-surface': 'flexi-card'},
    [
      AsciiEdges(
        style: simple ? AsciiFrameStyle.corners : AsciiFrameStyle.single,
      ),
      if (item.header != null)
        dom.div(classes: 'ascii-flexi-card-header', [item.header!]),
      dom.div(classes: 'ascii-flexi-card-icon', [item.icon]),
      dom.h3(classes: 'ascii-flexi-card-title', [
        if (item.href != null)
          dom.a(href: item.href!, events: events, label)
        else if (item.onTap != null)
          dom.button(
            attributes: const {'type': 'button'},
            events: events,
            label,
          )
        else
          ...label,
      ]),
      dom.p(classes: 'ascii-flexi-card-description', [
        Component.text(item.longText),
      ]),
      if (item.footer != null)
        dom.div(classes: 'ascii-flexi-card-footer', [item.footer!]),
    ],
  );
}
