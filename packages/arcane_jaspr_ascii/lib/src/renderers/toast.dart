import 'package:arcane_jaspr_ascii/src/art.dart';
import 'package:jaspr/jaspr.dart';

import 'package:arcane_jaspr/core/props/toast_props.dart';
import 'package:arcane_jaspr/core/rendering/base/toast_render_base.dart';

class AsciiToast extends ToastRenderBase {
  const AsciiToast(super.props, {super.key});

  @override
  Component get ornament => const AsciiEdges();

  @override
  String get classPrefix => 'ascii';

  @override
  String get loadingAccent => 'var(--foreground)';

  @override
  Map<String, String> get rootAttributes => const <String, String>{};

  @override
  Map<String, String> rootBaseStyles(String accentVar) =>
      const <String, String>{};

  @override
  Map<String, String> actionStyles() => const <String, String>{};

  @override
  String get dismissClasses => 'ascii-toast-dismiss';

  @override
  Map<String, String> get dismissStyles => const <String, String>{};
}

class AsciiToastContainer extends ToastContainerRenderBase {
  const AsciiToastContainer(super.props, {super.key});

  @override
  String get classPrefix => 'ascii';

  @override
  Component buildToast(ToastProps toast) => AsciiToast(toast);
}
