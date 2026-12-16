import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/rendering/base/breadcrumbs_render_base.dart';

class AsciiBreadcrumbs extends BreadcrumbsRenderBase {
  const AsciiBreadcrumbs(super.props, {super.key});

  @override
  Component get homeIcon => const dom.span(
    attributes: {'aria-hidden': 'true'},
    [Component.text('⌂ ')],
  );

  @override
  String get themePrefix => 'ascii';

  @override
  String get accentColor => 'var(--foreground)';

  @override
  Component separatorSpan(String separator) => dom.span(
    classes: 'ascii-breadcrumb-separator',
    styles: const dom.Styles(
      raw: <String, String>{
        'color': 'var(--muted-foreground)',
        'user-select': 'none',
      },
    ),
    <Component>[Component.text(separator)],
  );
}
