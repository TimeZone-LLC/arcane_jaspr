import 'package:arcane_jaspr_minimalism/src/motion/minimalism_motion_controller.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

/// Reveals content once on entering the viewport, with a visible server fallback.
class MinimalismReveal extends StatefulComponent {
  final Component child;
  final bool animated;
  final Duration delay;
  final Duration duration;
  final String? classes;

  const MinimalismReveal({
    required this.child,
    this.animated = true,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 700),
    this.classes,
    super.key,
  });

  @override
  State<MinimalismReveal> createState() => _MinimalismRevealState();
}

class _MinimalismRevealState extends State<MinimalismReveal> {
  MinimalismMotionController? _motion;

  bool get _animated =>
      component.animated && component.duration > Duration.zero;

  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(() {
      if (mounted) {
        _motion = MinimalismMotionController(
          context,
          animated: _animated,
          reveal: true,
        );
      }
    });
  }

  @override
  void didUpdateComponent(covariant MinimalismReveal oldComponent) {
    super.didUpdateComponent(oldComponent);
    _motion?.update(animated: _animated);
  }

  @override
  void dispose() {
    _motion?.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) => dom.div(
    <Component>[component.child],
    classes:
        'minimalism-reveal${component.classes == null ? '' : ' ${component.classes}'}',
    attributes: <String, String>{
      'data-animated': '$_animated',
      ...?_motion?.attributes,
    },
    styles: dom.Styles(
      raw: <String, String>{
        '--minimalism-reveal-delay':
            '${component.delay.inMilliseconds.clamp(0, 60000)}ms',
        '--minimalism-reveal-duration':
            '${component.duration.inMilliseconds.clamp(1, 60000)}ms',
      },
    ),
  );
}
