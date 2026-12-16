import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/props/flow_props.dart';
import 'package:arcane_jaspr/core/props/gutter_props.dart';
import 'package:arcane_jaspr/util/arcane.dart';

class AsciiRow extends StatelessComponent {
  final RowProps props;

  const AsciiRow(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-row',
      styles: dom.Styles(
        raw: {
          'display': 'flex',
          'flex-direction': 'row',
          'align-items': _crossAlign(props.crossAxisAlignment),
          'justify-content': _mainAlign(props.mainAxisAlignment),
          'width': props.mainAxisSize == MainAxisSize.max
              ? '100%'
              : 'fit-content',
          if (props.gap > 0) 'gap': '${props.gap}px',
        },
      ),
      props.children,
    );
  }
}

class AsciiColumn extends StatelessComponent {
  final ColumnProps props;

  const AsciiColumn(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-column',
      styles: dom.Styles(
        raw: {
          'display': 'flex',
          'flex-direction': 'column',
          'align-items': _crossAlign(props.crossAxisAlignment),
          'justify-content': _mainAlign(props.mainAxisAlignment),
          'height': props.mainAxisSize == MainAxisSize.max
              ? '100%'
              : 'fit-content',
          if (props.gap > 0) 'gap': '${props.gap}px',
        },
      ),
      props.children,
    );
  }
}

class AsciiCenter extends StatelessComponent {
  final CenterProps props;

  const AsciiCenter(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-center',
      styles: const dom.Styles(
        raw: {
          'display': 'flex',
          'align-items': 'center',
          'justify-content': 'center',
          'width': '100%',
          'height': '100%',
        },
      ),
      [props.child],
    );
  }
}

class AsciiSpacer extends StatelessComponent {
  final SpacerProps props;

  const AsciiSpacer(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-spacer',
      styles: dom.Styles(raw: {'flex': '${props.flex}'}),
      [],
    );
  }
}

class AsciiExpanded extends StatelessComponent {
  final ExpandedProps props;

  const AsciiExpanded(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-expanded',
      styles: dom.Styles(
        raw: {'flex': '${props.flex}', 'min-width': '0', 'min-height': '0'},
      ),
      [props.child],
    );
  }
}

class AsciiSizedBox extends StatelessComponent {
  final SizedBoxProps props;

  const AsciiSizedBox(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-sized-box',
      styles: dom.Styles(
        raw: {
          if (props.width != null)
            'width': props.width == double.infinity
                ? '100%'
                : '${props.width}px',
          if (props.height != null)
            'height': props.height == double.infinity
                ? '100%'
                : '${props.height}px',
          'flex-shrink': '0',
        },
      ),
      props.child != null ? [props.child!] : [],
    );
  }
}

class AsciiFlow extends StatelessComponent {
  final FlowProps props;

  const AsciiFlow(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-flow',
      styles: dom.Styles(
        raw: {
          'display': 'flex',
          'flex-wrap': 'wrap',
          if (props.direction == Axis.vertical) 'height': '100%',
          'flex-direction': props.direction == Axis.vertical
              ? (props.reverse ? 'column-reverse' : 'column')
              : (props.reverse ? 'row-reverse' : 'row'),
          'align-items': _crossAlign(props.crossAxisAlignment),
          'justify-content': _mainAlign(props.mainAxisAlignment),
          'align-content': _wrapAlign(props.wrapAlignment),
          'gap':
              '${props.rowGap ?? props.gap}px ${props.columnGap ?? props.gap}px',
        },
      ),
      props.children,
    );
  }
}

class AsciiGap extends StatelessComponent {
  final GapProps props;

  const AsciiGap(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-gap',
      styles: dom.Styles(
        raw: {
          if (props.horizontal)
            'width': '${props.size}px'
          else
            'height': '${props.size}px',
          'flex-shrink': '0',
        },
      ),
      [],
    );
  }
}

class AsciiPaddingWrapper extends StatelessComponent {
  final PaddingWrapperProps props;

  const AsciiPaddingWrapper(this.props, {super.key});

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'ascii-padding-wrapper',
      styles: dom.Styles(
        raw: {
          'padding':
              '${props.padding.top}px ${props.padding.right}px ${props.padding.bottom}px ${props.padding.left}px',
        },
      ),
      [props.child],
    );
  }
}

String _mainAlign(MainAxisAlignment alignment) {
  return switch (alignment) {
    MainAxisAlignment.start => 'flex-start',
    MainAxisAlignment.end => 'flex-end',
    MainAxisAlignment.center => 'center',
    MainAxisAlignment.spaceBetween => 'space-between',
    MainAxisAlignment.spaceAround => 'space-around',
    MainAxisAlignment.spaceEvenly => 'space-evenly',
  };
}

String _crossAlign(CrossAxisAlignment alignment) {
  return switch (alignment) {
    CrossAxisAlignment.start => 'flex-start',
    CrossAxisAlignment.end => 'flex-end',
    CrossAxisAlignment.center => 'center',
    CrossAxisAlignment.stretch => 'stretch',
    CrossAxisAlignment.baseline => 'baseline',
  };
}

String _wrapAlign(WrapAlignment alignment) {
  return switch (alignment) {
    WrapAlignment.start => 'flex-start',
    WrapAlignment.end => 'flex-end',
    WrapAlignment.center => 'center',
    WrapAlignment.spaceBetween => 'space-between',
    WrapAlignment.spaceAround => 'space-around',
    WrapAlignment.spaceEvenly => 'space-evenly',
  };
}
