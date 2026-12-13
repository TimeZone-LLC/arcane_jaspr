import 'package:arcane_jaspr/component/view/icon.dart';
import 'package:jaspr/jaspr.dart';

import 'package:arcane_jaspr/core/props/alert_props.dart';
import 'package:arcane_jaspr/core/rendering/base/alert_render_base.dart';

/// Win95 Alert renderer (neutralized skeleton).
class Win95Alert extends AlertRenderBase {
  const Win95Alert(super.props, {super.key});

  @override
  Component get defaultIcon => switch (props.color) {
    ColorVariant.success => ArcaneIcon.circleCheck(size: IconSize.xl),
    ColorVariant.warning => ArcaneIcon.triangleAlert(size: IconSize.xl),
    ColorVariant.destructive => ArcaneIcon.circleX(size: IconSize.xl),
    _ => ArcaneIcon.info(size: IconSize.xl),
  };

  @override
  String get rootClass => 'win95-alert ';

  @override
  Map<String, String> get rootAttributes => <String, String>{
    'role': 'alert',
    'data-variant': props.color.name,
    'data-style': props.variant.name,
  };

  @override
  Map<String, String> get rootLayoutStyles => const <String, String>{};

  @override
  Map<String, String> get containerStyles => const <String, String>{};

  @override
  String get iconClass => 'win95-alert-icon';

  @override
  Map<String, String> get iconStyles => const <String, String>{};

  @override
  String get contentClass => 'win95-alert-content';

  @override
  String get titleClass => 'win95-alert-title';

  @override
  Map<String, String> get titleStyles => const <String, String>{};

  @override
  String get descriptionClass => 'win95-alert-description';

  @override
  Map<String, String> get descriptionStyles => const <String, String>{};

  @override
  String get actionMarginTop => '12px';

  @override
  String get dismissClass => 'win95-alert-dismiss';

  @override
  Map<String, String> get dismissStyles => const <String, String>{};

  @override
  Component get dismissChild => const Component.text('x');
}
