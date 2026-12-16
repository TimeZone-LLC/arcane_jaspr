import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/props/disclosure_props.dart';
import 'package:arcane_jaspr/core/rendering/base/disclosure_render_base.dart';

class AsciiDisclosure extends DisclosureRenderBase {
  const AsciiDisclosure(super.props, {super.key});

  @override
  String get classPrefix => 'ascii';

  @override
  Map<String, String> containerStyles(DisclosureVariant variant) =>
      const <String, String>{};

  @override
  Map<String, String> summaryStyles(DisclosureVariant variant) =>
      const <String, String>{};

  @override
  Component buildChevron() => const dom.span(
    classes: 'ascii-disclosure-chevron',
    <Component>[Component.text('▼')],
  );

  @override
  (String padding, String border) contentVariant(DisclosureVariant variant) =>
      ('0', 'none');
}

class AsciiDisclosureGroup extends DisclosureGroupRenderBase {
  const AsciiDisclosureGroup(super.props, {super.key});

  @override
  String get classPrefix => 'ascii';

  @override
  Component buildDisclosure(DisclosureProps itemProps) =>
      AsciiDisclosure(itemProps);
}
