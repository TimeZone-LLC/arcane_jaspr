import 'dart:async';

import 'package:arcane_ui/src/feedback.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

part 'toast_manager.dart';

enum ToastVariant { info, success, warning, error, loading }

enum ToastPosition {
  topLeft,
  topCenter,
  topRight,
  bottomLeft,
  bottomCenter,
  bottomRight;

  bool get isTop => this == topLeft || this == topCenter || this == topRight;
}

class ToastAction {
  final String label;
  final VoidCallback onPressed;
  final bool destructive;
  const ToastAction({
    required this.label,
    required this.onPressed,
    this.destructive = false,
  });
}

/// A single nonmodal notification. Change its id to repeat the same message.
/// The timeout is in milliseconds. Zero keeps the notification visible.
class ArcaneToast extends StatefulWidget {
  final String message;
  final String? title, description, id;
  final ToastVariant variant;
  final ToastPosition position;
  final int duration;
  final bool dismissible;
  final ToastAction? action;
  final ArcaneGlyph? icon;
  final VoidCallback? onClose, onMouseEnter, onMouseLeave;
  final bool isExiting, isHovered, passThrough;

  VoidCallback? get onDismiss => onClose;
  final bool _stacked, _controlled;

  const ArcaneToast({
    required this.message,
    this.title,
    this.description,
    this.variant = ToastVariant.info,
    this.position = ToastPosition.bottomRight,
    this.duration = 4000,
    this.dismissible = true,
    this.action,
    this.icon,
    this.onClose,
    this.onMouseEnter,
    this.onMouseLeave,
    this.passThrough = false,
    this.id,
    super.key,
  }) : _stacked = false,
       _controlled = false,
       isHovered = false,
       isExiting = false;

  /// The owner controls the lifetime, hover state and exit of this notice.
  /// Actions and dismissal are separate requests. No local timer runs.
  const ArcaneToast.controlled({
    required this.message,
    this.title,
    this.description,
    this.variant = ToastVariant.info,
    this.position = ToastPosition.bottomRight,
    this.duration = 4000,
    this.dismissible = true,
    this.action,
    this.icon,
    this.id,
    this.isExiting = false,
    this.isHovered = false,
    this.onMouseEnter,
    this.onMouseLeave,
    VoidCallback? onDismiss,
    this.passThrough = false,
    super.key,
  }) : _stacked = false,
       _controlled = true,
       onClose = onDismiss;

  ArcaneToast._controlled(
    ArcaneToast item,
    this.position,
    Key identity,
    bool regionPassThrough,
  ) : _stacked = true,
      _controlled = true,
      isExiting = item.isExiting,
      isHovered = item.isHovered,
      passThrough = regionPassThrough || item.passThrough,
      onMouseEnter = item.onMouseEnter,
      onMouseLeave = item.onMouseLeave,
      title = item.title,
      message = item.message,
      description = item.description,
      variant = item.variant,
      duration = item.duration,
      dismissible = item.dismissible,
      action = item.action,
      icon = item.icon,
      id = item.id,
      onClose = item.onClose,
      super(key: identity);

  ArcaneToast._entry(
    ToastData data,
    ToastManager manager,
    ToastPosition fallback,
    this.passThrough,
  ) : _stacked = true,
      _controlled = false,
      isExiting = false,
      isHovered = false,
      onMouseEnter = null,
      onMouseLeave = null,
      title = data.title,
      message = data.message,
      description = data.description,
      variant = data.variant,
      position = data._position ?? fallback,
      duration = data.duration,
      dismissible = data.dismissible,
      action = data.action,
      icon = data.icon,
      id = data.id,
      onClose = (() {
        if (identical(manager._entries[data.id], data)) {
          manager.dismiss(data.id);
        }
      }),
      super(key: ValueKey((manager, data)));

  static ArcaneSonner container({
    required ToastManager manager,
    bool passThrough = false,
    ToastPosition position = ToastPosition.bottomRight,
    int maxVisible = 3,
    double gap = 12,
    double offset = 20,
    double? edgeOffset,
    Key? key,
  }) => ArcaneSonner(
    manager: manager,
    passThrough: passThrough,
    position: position,
    maxVisible: maxVisible,
    gap: gap,
    offset: offset,
    edgeOffset: edgeOffset,
    key: key,
  );

  @override
  State<ArcaneToast> createState() => _ToastState();
}

class _ToastState extends State<ArcaneToast> {
  Timer? timer;
  bool presented = false, closed = false, hovered = false, focused = false;

  void schedule() {
    timer?.cancel();
    if (widget._controlled ||
        !presented ||
        closed ||
        hovered ||
        focused ||
        widget.duration <= 0) {
      return;
    }
    timer = Timer(Duration(milliseconds: widget.duration), finish);
  }

  void finish({bool activate = false}) {
    if (!mounted || closed) return;
    timer?.cancel();
    final current = widget;
    setState(() => closed = true);
    try {
      if (activate) current.action?.onPressed();
    } finally {
      current.onClose?.call();
    }
  }

  @override
  void didUpdateWidget(ArcaneToast oldWidget) {
    if (widget.isExiting && !oldWidget.isExiting) {
      hovered = false;
      focused = false;
    }
    if (oldWidget._controlled != widget._controlled ||
        oldWidget.id != widget.id ||
        oldWidget.message != widget.message ||
        oldWidget.title != widget.title ||
        oldWidget.description != widget.description ||
        oldWidget.variant != widget.variant) {
      if (closed) {
        hovered = false;
        focused = false;
        presented = false;
      }
      closed = false;
      schedule();
    } else if (oldWidget.duration != widget.duration) {
      schedule();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (closed) return const SizedBox.shrink();
    final owner = widget;
    bool active() =>
        mounted && !closed && identical(widget, owner) && !owner.isExiting;
    final action = owner.action;
    void request({bool activate = false}) {
      if (!active()) return;
      if (!owner._controlled) {
        finish(activate: activate);
      } else if (activate) {
        action?.onPressed();
      } else {
        owner.onClose?.call();
      }
    }

    final alert = ArcaneAlert(
      title: widget.title,
      message: widget.message,
      child: widget.description == null ? null : Text(widget.description!),
      color: switch (widget.variant) {
        ToastVariant.success => ColorVariant.success,
        ToastVariant.warning => ColorVariant.warning,
        ToastVariant.error => ColorVariant.destructive,
        _ => ColorVariant.info,
      },
      icon:
          widget.icon ??
          (widget.variant == ToastVariant.loading
              ? ArcaneIcon.loaderCircle()
              : null),
      action: action == null
          ? null
          : Button(
              label: action.label,
              variant: action.destructive
                  ? ButtonVariant.destructive
                  : ButtonVariant.primary,
              onPressed: () => request(activate: true),
            ),
    );
    return ToastSurface(
      position: widget.position,
      stacked: widget._stacked,
      isHovered: owner.isHovered,
      isExiting: owner.isExiting,
      passThrough: owner.passThrough,
      id: widget.id,
      content: AlertBody(
        alert,
        owner.dismissible && (!owner._controlled || owner.onClose != null)
            ? request
            : null,
      ),
      onPresent: () {
        if (!mounted || !identical(widget, owner) || presented) return;
        presented = true;
        schedule();
      },
      onHover: (value) {
        if (!active() || hovered == value) return;
        hovered = value;
        schedule();
        (value ? owner.onMouseEnter : owner.onMouseLeave)?.call();
      },
      onFocus: (value) {
        if (!active() || focused == value) return;
        focused = value;
        schedule();
      },
    );
  }
}

/// The host signals first presentation so server rendering never starts timers.
class ToastSurface extends Widget {
  final ToastPosition position;
  final String? id;
  final bool stacked, isHovered, isExiting, passThrough;
  final AlertBody content;
  final VoidCallback onPresent;
  final ValueChanged<bool> onHover, onFocus;
  const ToastSurface({
    required this.position,
    required this.id,
    this.stacked = false,
    this.isHovered = false,
    this.isExiting = false,
    this.passThrough = false,
    required this.content,
    required this.onPresent,
    required this.onHover,
    required this.onFocus,
  });
}
