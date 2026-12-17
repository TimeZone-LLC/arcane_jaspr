import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/sidebar.dart';
import 'package:arcane_ui/src/widgets.dart';

class ArcaneInlineHeroBanner extends StatefulWidget {
  final String message;
  final String? ctaText, ctaHref;
  final VoidCallback? onCtaClick, onDismiss;
  final bool dismissible;
  final ArcaneGlyph? icon;
  const ArcaneInlineHeroBanner({
    required this.message,
    this.ctaText,
    this.ctaHref,
    this.onCtaClick,
    this.onDismiss,
    this.dismissible = true,
    this.icon,
    super.key,
  });
  @override
  State<ArcaneInlineHeroBanner> createState() => _AnnouncementState();
}

class ArcaneTopAnnouncementBar extends ArcaneInlineHeroBanner {
  const ArcaneTopAnnouncementBar({
    required super.message,
    super.ctaText,
    super.ctaHref,
    super.onCtaClick,
    super.onDismiss,
    super.key,
  });
}

class _AnnouncementState extends State<ArcaneInlineHeroBanner> {
  bool dismissed = false;

  @override
  void didUpdateWidget(ArcaneInlineHeroBanner previous) {
    super.didUpdateWidget(previous);
    if (previous.message != widget.message || !widget.dismissible) {
      dismissed = false;
    }
  }

  void close() {
    if (dismissed) return;
    setState(() => dismissed = true);
    widget.onDismiss?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (dismissed) return const SizedBox.shrink();
    final target = widget.onCtaClick == null
        ? linkDestination(widget.ctaHref)
        : null;
    final label = widget.ctaText;
    final body = Row(
      spacing: 8,
      children: [
        ?widget.icon,
        Expanded(
          child: Collection(
            gap: 4,
            children: [
              Text(widget.message),
              if (label != null)
                NavigationAction(
                  location: target,
                  button: Button.ghost(
                    label: label,
                    onPressed:
                        widget.onCtaClick ?? linkAction(context, target, label),
                  ),
                ),
            ],
          ),
        ),
        if (widget.dismissible)
          IconButton(
            icon: ArcaneIcon.x(),
            tooltip: 'Dismiss announcement',
            onPressed: close,
          ),
      ],
    );
    if (widget is! ArcaneTopAnnouncementBar) return body;
    return Container(
      color: Color(context.theme.colors.surface),
      padding: const EdgeInsets.all(12),
      child: body,
    );
  }
}
