import 'package:arcane_jaspr_ascii/src/art.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/props/empty_state_props.dart';
import 'package:arcane_jaspr/core/rendering/base/empty_state_render_base.dart';

class AsciiEmptyState extends EmptyStateRenderBase {
  const AsciiEmptyState(super.props, {super.key});

  @override
  String get contentClass => 'ascii-empty-state-content';

  @override
  Map<String, String> get contentStyles => const <String, String>{};

  @override
  String get iconClass => 'ascii-empty-state-icon';

  @override
  Map<String, String> get iconStyles => const <String, String>{};

  @override
  String get actionsClass => 'ascii-empty-state-actions';

  @override
  Map<String, String> get actionsStyles => const <String, String>{};

  @override
  List<Component> buildBody() => <Component>[
    const AsciiArt('   ✧   ·  ⋆\n  ╭──────╮\n  │  ∅   │\n  ╰──────╯'),
    dom.h3(classes: 'ascii-empty-state-title', <Component>[
      Component.text(props.title),
    ]),
    if (props.description != null)
      dom.p(classes: 'ascii-empty-state-description', <Component>[
        Component.text(props.description!),
      ]),
  ];

  @override
  Component buildRoot(Component content, Map<String, String> extraStyles) =>
      dom.div(
        classes: 'ascii-empty-state',
        attributes: <String, String>{
          if (props.variant == EmptyStateStyleVariant.card)
            'data-arcane-surface': 'empty-state-card',
        },
        styles: dom.Styles(raw: <String, String>{...extraStyles}),
        <Component>[content],
      );
}
