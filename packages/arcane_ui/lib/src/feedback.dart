import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Set isOpen to control visibility from the parent. Without it, the dialog
/// opens when mounted and closes after one decision.
class ArcaneConfirmDialog extends StatelessWidget {
  final String title, message, confirmText, cancelText;
  final VoidCallback? onConfirm, onCancel;
  final bool destructive;
  final bool? isOpen;
  final ArcaneGlyph? icon;
  const ArcaneConfirmDialog({
    required this.title,
    required this.message,
    this.confirmText = 'Confirm',
    this.cancelText = 'Cancel',
    this.onConfirm,
    this.onCancel,
    this.destructive = false,
    this.icon,
    this.isOpen,
    super.key,
  });
  @override
  Widget build(BuildContext context) => _Prompt(
    title: title,
    message: message,
    icon: icon,
    isOpen: isOpen,
    accept: confirmText,
    cancel: cancelText,
    destructive: destructive,
    onAccept: onConfirm,
    onDismiss: onCancel,
  );
}

class ArcaneAlertDialog extends StatelessWidget {
  final String title, message, buttonText;
  final VoidCallback? onDismiss;
  final ArcaneGlyph? icon;
  final bool? isOpen;
  const ArcaneAlertDialog({
    required this.title,
    required this.message,
    this.buttonText = 'OK',
    this.onDismiss,
    this.icon,
    this.isOpen,
    super.key,
  });

  @override
  Widget build(BuildContext context) => _Prompt(
    title: title,
    message: message,
    icon: icon,
    isOpen: isOpen,
    accept: buttonText,
    onAccept: onDismiss,
    onDismiss: onDismiss,
  );
}

class _Prompt extends StatefulWidget {
  final String title, message, accept;
  final String? cancel;
  final VoidCallback? onAccept, onDismiss;
  final ArcaneGlyph? icon;
  final bool destructive;
  final bool? isOpen;
  const _Prompt({
    required this.title,
    required this.message,
    required this.accept,
    required this.icon,
    required this.isOpen,
    required this.onAccept,
    required this.onDismiss,
    this.cancel,
    this.destructive = false,
  });
  @override
  State<_Prompt> createState() => _PromptState();
}

class _PromptState extends State<_Prompt> {
  bool open = true;
  void finish(VoidCallback? action) {
    if (!(widget.isOpen ?? open)) return;
    if (widget.isOpen == null) setState(() => open = false);
    action?.call();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    void dismiss() => finish(w.onDismiss);
    return ArcaneDialog(
      isOpen: w.isOpen ?? open,
      alert: true,
      title: w.title,
      showCloseButton: false,
      showTitleCloseButton: true,
      onClose: dismiss,
      children: [?w.icon, Text(w.message)],
      actions: [
        // Native and web focus the first action. Never default to deletion.
        if (w.cancel != null)
          Button.outline(label: w.cancel, onPressed: dismiss),
        Button(
          label: w.accept,
          variant: w.destructive
              ? ButtonVariant.destructive
              : ButtonVariant.primary,
          onPressed: () => finish(w.onAccept),
        ),
      ],
    );
  }
}

enum EmptyStateStyleVariant { centered, compact, card }

enum EmptyStateSizeVariant { sm, md, lg }

typedef EmptyStateStyle = EmptyStateStyleVariant;
typedef EmptyStateSize = EmptyStateSizeVariant;

class ArcaneEmptyState extends StatelessWidget {
  final ArcaneGlyph? icon;
  final String title;
  final String? description;
  final Widget? action, secondaryAction;
  final EmptyStateStyle variant;
  final EmptyStateSize size;
  const ArcaneEmptyState({
    required this.title,
    this.icon,
    this.description,
    this.action,
    this.secondaryAction,
    this.variant = EmptyStateStyle.centered,
    this.size = EmptyStateSize.md,
    super.key,
  });
  ArcaneEmptyState.noResults({
    this.title = 'No results found',
    this.description = 'Try adjusting your search or filter criteria.',
    this.action,
    this.secondaryAction,
    this.variant = EmptyStateStyle.centered,
    this.size = EmptyStateSize.md,
    super.key,
  }) : icon = ArcaneIcon.search(size: IconSize.lg);

  ArcaneEmptyState.noData({
    this.title = 'No data yet',
    this.description = 'Start by adding your first item.',
    this.action,
    this.secondaryAction,
    this.variant = EmptyStateStyle.centered,
    this.size = EmptyStateSize.md,
    super.key,
  }) : icon = ArcaneIcon.database(size: IconSize.lg);

  ArcaneEmptyState.error({
    this.title = 'Something went wrong',
    this.description = 'An error occurred while loading the content.',
    this.action,
    this.secondaryAction,
    this.variant = EmptyStateStyle.centered,
    this.size = EmptyStateSize.md,
    super.key,
  }) : icon = ArcaneIcon.triangleAlert(size: IconSize.lg);

  ArcaneEmptyState.offline({
    this.title = 'You\'re offline',
    this.description = 'Check your internet connection and try again.',
    this.action,
    this.secondaryAction,
    this.variant = EmptyStateStyle.centered,
    this.size = EmptyStateSize.md,
    super.key,
  }) : icon = ArcaneIcon.wifiOff(size: IconSize.lg);

  @override
  Widget build(BuildContext context) {
    final themed = themedEmptyState(this, context.theme);
    if (themed != null) return themed;
    final compact = variant == EmptyStateStyle.compact;
    final gap = switch (size) {
      EmptyStateSize.sm => 6.0,
      EmptyStateSize.md => 10.0,
      EmptyStateSize.lg => 16.0,
    };
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      spacing: gap,
      children: [
        ?icon,
        Text(title, heading: true),
        if (description != null) Text(description!, muted: true),
        if (action != null || secondaryAction != null)
          Wrap(
            alignment: compact ? WrapAlignment.start : WrapAlignment.center,
            spacing: gap,
            runSpacing: gap,
            children: [?action, ?secondaryAction],
          ),
      ],
    );
    return switch (variant) {
      EmptyStateStyle.card => Card(
        padding: EdgeInsets.all(gap * 2),
        child: body,
      ),
      EmptyStateStyle.centered => Padding(
        padding: EdgeInsets.all(gap),
        child: body,
      ),
      EmptyStateStyle.compact => body,
    };
  }
}

enum AlertStyle { subtle, solid, outline, accent }

enum BadgeVariant {
  status,
  primary,
  secondary,
  successSolid,
  warningSolid,
  errorSolid,
  infoSolid,
  outline,
}

enum StatusType { online, offline, busy, away, success, error, warning, info }

/// Computed once per render so both adapters use the same ink and surface.
typedef FeedbackColors = ({int background, int border, int label, int mark});

int _readable(int preferred, int background) {
  if (contrastRatio(preferred, background) >= 4.5) return preferred;
  return contrastRatio(0xffffffff, background) >= 4.5 ? 0xffffffff : 0xff000000;
}

int _mix(int base, int accent, int percent) {
  int channel(int shift) =>
      ((((base >> shift) & 255) * (100 - percent) +
                  ((accent >> shift) & 255) * percent) /
              100)
          .round();
  return 0xff000000 | (channel(16) << 16) | (channel(8) << 8) | channel(0);
}

class ArcaneStatusBadge extends Widget {
  final String label;
  final ComponentSize size;
  final BadgeVariant variant;
  final StatusType status;
  final bool showDot;
  final Color? accentColor, background, borderColor, labelColor;
  final ArcaneGlyph? icon;
  const ArcaneStatusBadge({
    required this.label,
    this.size = ComponentSize.md,
    this.variant = BadgeVariant.status,
    this.status = StatusType.info,
    this.showDot = true,
    this.accentColor,
    this.icon,
    this.background,
    this.borderColor,
    this.labelColor,
    super.key,
  });
  const ArcaneStatusBadge.success(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
    bool showDot = true,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.success,
         showDot: showDot,
       );
  const ArcaneStatusBadge.warning(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
    bool showDot = true,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.warning,
         showDot: showDot,
       );
  const ArcaneStatusBadge.error(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
    bool showDot = true,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.error,
         showDot: showDot,
       );
  const ArcaneStatusBadge.info(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
    bool showDot = true,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.info,
         showDot: showDot,
       );
  const ArcaneStatusBadge.offline(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
    bool showDot = true,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.offline,
         showDot: showDot,
       );
  const ArcaneStatusBadge.custom({
    required String label,
    required Color? accentColor,
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
    bool showDot = true,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         accentColor: accentColor,
         status: StatusType.info,
         showDot: showDot,
       );
  const ArcaneStatusBadge.successSolid(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.success,
         showDot: false,
         variant: BadgeVariant.successSolid,
       );
  const ArcaneStatusBadge.warningSolid(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.warning,
         showDot: false,
         variant: BadgeVariant.warningSolid,
       );
  const ArcaneStatusBadge.errorSolid(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.error,
         showDot: false,
         variant: BadgeVariant.errorSolid,
       );
  const ArcaneStatusBadge.infoSolid(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.info,
         showDot: false,
         variant: BadgeVariant.infoSolid,
       );
  const ArcaneStatusBadge.outline(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.info,
         showDot: false,
         variant: BadgeVariant.outline,
       );
  const ArcaneStatusBadge.primary(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.info,
         showDot: false,
         variant: BadgeVariant.primary,
       );
  const ArcaneStatusBadge.secondary(
    String label, {
    ComponentSize size = ComponentSize.md,
    ArcaneGlyph? icon,
    Key? key,
  }) : this(
         label: label,
         size: size,
         icon: icon,
         key: key,
         status: StatusType.info,
         showDot: false,
         variant: BadgeVariant.secondary,
       );

  bool get hasDot => variant == BadgeVariant.status && showDot && icon == null;
  double get fontSize => switch (size) {
    ComponentSize.sm => 12,
    ComponentSize.md => 14,
    ComponentSize.lg => 16,
  };

  FeedbackColors resolve(Palette p) {
    final tone = switch (variant) {
      BadgeVariant.primary => p.accent,
      BadgeVariant.secondary => p.background,
      BadgeVariant.outline => p.surface,
      BadgeVariant.successSolid => p.fill(ButtonVariant.success),
      BadgeVariant.warningSolid => p.fill(ButtonVariant.warning),
      BadgeVariant.errorSolid => p.fill(ButtonVariant.destructive),
      BadgeVariant.infoSolid => p.fill(ButtonVariant.info),
      BadgeVariant.status => switch (status) {
        StatusType.success ||
        StatusType.online => p.fill(ButtonVariant.success),
        StatusType.warning || StatusType.away => p.fill(ButtonVariant.warning),
        StatusType.error ||
        StatusType.busy => p.fill(ButtonVariant.destructive),
        StatusType.offline => p.muted,
        StatusType.info => p.fill(ButtonVariant.info),
      },
    };
    final accent = accentColor?.value ?? tone;
    final surface =
        background?.value ??
        (variant == BadgeVariant.status ? _mix(p.surface, accent, 10) : tone);
    final ink = _readable(
      variant == BadgeVariant.primary ? p.onAccent : p.ink,
      surface,
    );
    final mark = contrastRatio(accent, surface) >= 3 ? accent : ink;
    return (
      background: surface,
      label: labelColor?.value ?? ink,
      mark: mark,
      border:
          borderColor?.value ??
          switch (variant) {
            BadgeVariant.outline => p.muted,
            BadgeVariant.status => mark,
            _ => surface,
          },
    );
  }
}

class ArcaneAlert extends StatefulWidget {
  final ColorVariant color;
  final String? title;
  final String? message;
  final Widget? child;
  final AlertStyle variant;
  final ArcaneGlyph? icon;
  final bool showIcon;
  final bool dismissible;
  final void Function()? onDismiss;
  final Widget? action;

  const ArcaneAlert({
    required this.color,
    this.title,
    this.message,
    this.child,
    this.variant = AlertStyle.subtle,
    this.icon,
    this.showIcon = true,
    this.dismissible = false,
    this.onDismiss,
    this.action,
    super.key,
  });

  const ArcaneAlert.info({
    this.title,
    this.message,
    this.child,
    this.variant = AlertStyle.subtle,
    this.icon,
    this.showIcon = true,
    this.dismissible = false,
    this.onDismiss,
    this.action,
    super.key,
  }) : color = ColorVariant.info;

  const ArcaneAlert.success({
    this.title,
    this.message,
    this.child,
    this.variant = AlertStyle.subtle,
    this.icon,
    this.showIcon = true,
    this.dismissible = false,
    this.onDismiss,
    this.action,
    super.key,
  }) : color = ColorVariant.success;

  const ArcaneAlert.warning({
    this.title,
    this.message,
    this.child,
    this.variant = AlertStyle.subtle,
    this.icon,
    this.showIcon = true,
    this.dismissible = false,
    this.onDismiss,
    this.action,
    super.key,
  }) : color = ColorVariant.warning;

  const ArcaneAlert.error({
    this.title,
    this.message,
    this.child,
    this.variant = AlertStyle.subtle,
    this.icon,
    this.showIcon = true,
    this.dismissible = false,
    this.onDismiss,
    this.action,
    super.key,
  }) : color = ColorVariant.destructive;

  ArcaneGlyph? get mark => !showIcon
      ? null
      : icon ??
            switch (color) {
              ColorVariant.destructive => ArcaneIcon.circleAlert(),
              ColorVariant.warning => ArcaneIcon.triangleAlert(),
              ColorVariant.success => ArcaneIcon.circleCheck(),
              _ => ArcaneIcon.info(),
            };
  bool get urgent =>
      color == ColorVariant.destructive || color == ColorVariant.warning;

  FeedbackColors resolve(Palette p) {
    final tone = switch (color) {
      ColorVariant.secondary => p.muted,
      _ => p.fill(ButtonVariant.values.byName(color.name)),
    };
    final surface = switch (variant) {
      AlertStyle.outline => p.surface,
      AlertStyle.solid => tone,
      AlertStyle.accent => _mix(p.surface, tone, 22),
      AlertStyle.subtle => _mix(p.surface, tone, 8),
    };
    final ink = _readable(p.ink, surface);
    final mark = _readable(tone, surface);
    return (
      background: surface,
      label: ink,
      mark: mark,
      border: switch (variant) {
        AlertStyle.solid => surface,
        AlertStyle.subtle => _mix(surface, mark, 32),
        _ => mark,
      },
    );
  }

  @override
  State<ArcaneAlert> createState() => _AlertState();
}

class _AlertState extends State<ArcaneAlert> {
  bool dismissed = false;
  @override
  void didUpdateWidget(ArcaneAlert oldWidget) {
    if (oldWidget.message != widget.message ||
        oldWidget.title != widget.title ||
        oldWidget.color != widget.color ||
        !widget.dismissible) {
      dismissed = false;
    }
  }

  void dismiss() {
    if (!mounted || dismissed || !widget.dismissible) return;
    setState(() => dismissed = true);
    widget.onDismiss?.call();
  }

  @override
  Widget build(BuildContext context) => dismissed
      ? const SizedBox.shrink()
      : AlertBody(widget, widget.dismissible ? dismiss : null);
}

/// Host adapters expose the announcement separately from its actions.
class AlertBody extends Widget {
  final ArcaneAlert alert;
  final VoidCallback? dismiss;
  const AlertBody(this.alert, this.dismiss);
  List<Widget> get actions => [
    ?alert.action,
    if (dismiss != null)
      Button.outline(
        label: 'Dismiss',
        semanticLabel: 'Dismiss ${alert.title ?? 'alert'}',
        onPressed: dismiss,
      ),
  ];
}
