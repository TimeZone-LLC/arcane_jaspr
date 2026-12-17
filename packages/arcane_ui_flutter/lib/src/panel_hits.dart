import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Empty padding and static text can fall through the overlay, while the
/// framework still dispatches hits on controls with the correct transforms.
class PanelHits extends SingleChildRenderObjectWidget {
  final bool controlsOnly;
  const PanelHits({required this.controlsOnly, required super.child});
  @override
  RenderPanelHits createRenderObject(BuildContext context) =>
      RenderPanelHits(controlsOnly);
  @override
  void updateRenderObject(BuildContext context, RenderPanelHits renderObject) {
    renderObject.controlsOnly = controlsOnly;
  }
}

class RenderPanelHits extends RenderProxyBox {
  bool controlsOnly;
  RenderPanelHits(this.controlsOnly);

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (controlsOnly) {
      final probe = BoxHitTestResult();
      if (!super.hitTest(probe, position: position)) return false;
      final interactive = probe.path.any((entry) {
        final target = entry.target;
        if (target is! RenderSemanticsAnnotations) return false;
        final p = target.properties;
        return p.button == true ||
            p.link == true ||
            p.textField == true ||
            p.slider == true ||
            p.checked != null ||
            p.toggled != null ||
            p.onTap != null;
      });
      if (!interactive) return false;
    }
    return super.hitTest(result, position: position);
  }
}
