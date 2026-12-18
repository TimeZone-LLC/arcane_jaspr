import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/layout.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/sidebar.dart';
import 'package:arcane_ui/src/views.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

class Screen extends StatelessWidget {
  final Widget child;
  final Widget? sidebar;
  final Widget? header;
  final Widget? footer;
  final Widget? fab;
  final Widget? foreground;
  final Widget? background;
  final bool gutter;
  final String? title;
  final String? subtitle;
  final List<Widget> actions;
  final BarBackButtonMode backButtonMode;
  final void Function()? onBack;

  const Screen({
    this.child = const SizedBox.shrink(),
    this.sidebar,
    this.header,
    this.footer,
    this.fab,
    this.foreground,
    this.background,
    this.gutter = true,
    this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    this.backButtonMode = BarBackButtonMode.never,
    this.onBack,
    super.key,
  });

  @override
  Widget build(BuildContext context) => FillScreen(
    sidebar: sidebar,
    header:
        header ??
        ((title != null ||
                subtitle != null ||
                actions.isNotEmpty ||
                onBack != null)
            ? Bar(
                titleText: title,
                subtitleText: subtitle,
                trailing: actions,
                backButton: backButtonMode,
                onBack: onBack,
              )
            : null),
    footer: footer,
    fab: fab,
    foreground: foreground,
    background: background,
    gutter: gutter,
    child: child,
  );
}

abstract class AbstractStatelessScreen extends StatelessWidget {
  final Widget? header;
  final Widget? footer;
  final Widget? fab;
  final Widget? foreground;
  final Widget? background;
  final bool gutter;

  const AbstractStatelessScreen({
    this.header,
    this.footer,
    this.fab,
    this.foreground,
    this.background,
    this.gutter = true,
    super.key,
  });
}

abstract class AbstractStatefulScreen extends StatefulWidget {
  final Widget? header;
  final Widget? footer;
  final Widget? fab;
  final Widget? foreground;
  final Widget? background;
  final bool gutter;

  const AbstractStatefulScreen({
    this.header,
    this.footer,
    this.fab,
    this.foreground,
    this.background,
    this.gutter = true,
    super.key,
  });
}

class FillScreen extends AbstractStatelessScreen {
  final Widget child;
  final Widget? sidebar;

  const FillScreen({
    required this.child,
    this.sidebar,
    super.header,
    super.footer,
    super.fab,
    super.foreground,
    super.background,
    super.gutter,
    super.key,
  });

  /// A vertical flex with expanding children needs a finite body, as does
  /// a scroll view that already owns the vertical scroll position.
  bool get boundedBody => switch (child) {
    Flex(direction: Axis.vertical, :final children) => children.any(
      (item) => item is Flexible,
    ),
    SingleChildScrollView(scrollDirection: Axis.vertical) => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) => ScreenFrame(this);
}

/// Hosts own the viewport and keyboard insets. A compact screen keeps its
/// header and footer in the scrolling content to accommodate larger text.
class ScreenFrame extends Widget {
  final FillScreen screen;
  const ScreenFrame(this.screen, {super.key});
}

class SliverScreen extends AbstractStatefulScreen {
  final Widget sliver;
  final Widget? sidebar;

  const SliverScreen({
    required this.sliver,
    this.sidebar,
    super.header,
    super.footer,
    super.fab,
    super.foreground,
    super.background,
    super.gutter,
    super.key,
  });

  @override
  State<SliverScreen> createState() => _SliverScreenState();
}

class _SliverScreenState extends State<SliverScreen> {
  @override
  Widget build(BuildContext context) => FillScreen(
    sidebar: widget.sidebar,
    header: widget.header,
    footer: widget.footer,
    fab: widget.fab,
    foreground: widget.foreground,
    background: widget.background,
    gutter: widget.gutter,
    child: widget.sliver,
  );
}

class ArcaneNotFoundAction {
  final String label;
  final String href;
  final bool primary;
  final String? ariaLabel;

  const ArcaneNotFoundAction({
    required this.label,
    required this.href,
    this.primary = false,
    this.ariaLabel,
  });
}

class ArcaneNotFoundPage extends StatelessWidget {
  final String? id;
  final String applicationName;
  final String code;
  final String title;
  final String description;
  final String? requestedPath;
  final String? diagnosticCode;
  final List<ArcaneNotFoundAction> actions;

  /// Emits a top-level `<main>` and viewport-filling layout when true. Set to
  /// false when placing the surface inside a scaffold that already owns its
  /// main landmark; the root then becomes a labeled `<section>`.
  final bool standalone;
  final ValueChanged<Uri>? onNavigate;

  const ArcaneNotFoundPage({
    this.id,
    this.applicationName = 'Application',
    this.code = '404',
    this.title = 'Page not found',
    this.description =
        'The page you requested does not exist or is no longer available.',
    this.requestedPath,
    this.diagnosticCode,
    this.actions = const <ArcaneNotFoundAction>[
      ArcaneNotFoundAction(label: 'Return home', href: '/', primary: true),
    ],
    this.standalone = true,
    this.onNavigate,
    super.key,
  });

  Widget recovery(BuildContext context, ArcaneNotFoundAction action) {
    final uri = linkDestination(action.href);
    return NavigationAction(
      location: uri,
      button: Button(
        label: action.label,
        onNavigate: onNavigate,
        semanticLabel: action.ariaLabel,
        variant: action.primary ? ButtonVariant.primary : ButtonVariant.outline,
        onPressed: linkAction(context, uri, action.label, navigate: onNavigate),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ArcanePage(
    id: id,
    standalone: standalone,
    title: title,
    eyebrow: '$applicationName · $code',
    description: description,
    width: ArcanePageWidth.reading,
    body: Collection(
      children: [
        if (requestedPath != null) Text('Requested path: $requestedPath'),
        if (diagnosticCode != null) Text('Reference: $diagnosticCode'),
        if (actions.isNotEmpty)
          NavigationRegion(
            label: 'Recovery options',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final action in actions) recovery(context, action),
              ],
            ),
          ),
      ],
    ),
  );
}

class FabSocket extends StatelessWidget {
  final Widget child;

  const FabSocket({required this.child, super.key});

  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.bottomRight,
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

class Fab extends StatelessWidget implements ButtonSource {
  final String? label;
  final ArcaneGlyph icon;
  final void Function()? onPressed;
  final bool preserveDefaultAction;
  final ValueChanged<Uri>? onNavigate;
  final String? href;

  const Fab({
    required this.icon,
    this.label,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.onNavigate,
    this.href,
    super.key,
  });

  @override
  Button get button => Button.primary(
    icon: icon,
    label: label,
    href: href,
    onPressed: onPressed,
    onNavigate: onNavigate,
    preserveDefaultAction: preserveDefaultAction,
  );

  @override
  Widget build(BuildContext context) {
    final button = this.button;
    final target = button.destination;
    return target == null
        ? button
        : NavigationAction(button: button, location: target);
  }
}

class IconButton extends StatelessWidget implements ButtonSource {
  final ArcaneGlyph icon;
  final void Function()? onPressed;
  final bool preserveDefaultAction;
  final ValueChanged<Uri>? onNavigate;
  final ButtonVariant variant;
  final ButtonSize size;
  final bool disabled;
  final bool loading;
  final String? href;
  final String? tooltip;
  final String? semanticLabel;

  const IconButton({
    required this.icon,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.onNavigate,
    this.variant = ButtonVariant.ghost,
    this.size = ButtonSize.icon,
    this.disabled = false,
    this.loading = false,
    this.href,
    this.tooltip,
    this.semanticLabel,
    super.key,
  });

  const IconButton.primary({
    required this.icon,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.onNavigate,
    this.size = ButtonSize.icon,
    this.disabled = false,
    this.loading = false,
    this.href,
    this.tooltip,
    this.semanticLabel,
    super.key,
  }) : variant = ButtonVariant.primary;

  const IconButton.secondary({
    required this.icon,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.onNavigate,
    this.size = ButtonSize.icon,
    this.disabled = false,
    this.loading = false,
    this.href,
    this.tooltip,
    this.semanticLabel,
    super.key,
  }) : variant = ButtonVariant.secondary;

  const IconButton.outline({
    required this.icon,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.onNavigate,
    this.size = ButtonSize.icon,
    this.disabled = false,
    this.loading = false,
    this.href,
    this.tooltip,
    this.semanticLabel,
    super.key,
  }) : variant = ButtonVariant.outline;

  const IconButton.ghost({
    required this.icon,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.onNavigate,
    this.size = ButtonSize.icon,
    this.disabled = false,
    this.loading = false,
    this.href,
    this.tooltip,
    this.semanticLabel,
    super.key,
  }) : variant = ButtonVariant.ghost;

  const IconButton.destructive({
    required this.icon,
    this.onPressed,
    this.preserveDefaultAction = false,
    this.onNavigate,
    this.size = ButtonSize.icon,
    this.disabled = false,
    this.loading = false,
    this.href,
    this.tooltip,
    this.semanticLabel,
    super.key,
  }) : variant = ButtonVariant.destructive;

  @override
  Button get button => Button(
    icon: icon,
    semanticLabel: semanticLabel ?? tooltip ?? icon.description,
    disabled: disabled,
    loading: loading,
    size: size,
    variant: variant,
    href: href,
    onPressed: onPressed,
    onNavigate: onNavigate,
    preserveDefaultAction: preserveDefaultAction,
  );

  @override
  Widget build(BuildContext context) {
    final button = this.button;
    final uri = button.destination;
    if (uri == null && tooltip == null) return button;
    return NavigationAction(button: button, location: uri, tooltip: tooltip);
  }
}

class ArcaneItem extends Widget {
  final Widget child;
  final String? href;
  final bool external;
  final ValueChanged<Uri>? onNavigate;
  Widget linkContent(ArcaneTheme theme) {
    final sheet = theme.controls?.buttonStyle;
    final text = child;
    if (sheet == null ||
        text is! Text ||
        text.style != null ||
        text.role != TextRole.inline ||
        text.color != null ||
        text.heading ||
        text.size != null ||
        text.weight != null ||
        text.muted ||
        text.decoration != null ||
        text.transform != null ||
        text.family != null ||
        text.fontStyle != null ||
        text.lineHeight != null ||
        text.letterSpacing != null ||
        text.overflow != null ||
        text.key != null) {
      return child;
    }
    final bold =
        sheet == ButtonStyleId.neucomic || sheet == ButtonStyleId.neubrutalism;
    final ink = bold
        ? theme.colors.ink
        : sheet == ButtonStyleId.ascii
        ? theme.colors.accent
        : theme.colors.roles?.isDark == true
        ? 0xff9e9eff
        : 0xff0000ee;
    return Text(
      text.data,
      style: text
          .resolve(theme)
          .copyWith(
            color: Color(ink),
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            decoration: TextDecoration.underline,
          ),
      selectable: text.selectable,
      maxLines: text.maxLines,
      textAlign: text.textAlign,
      whiteSpace: text.whiteSpace,
      softWrap: text.softWrap,
    );
  }

  const ArcaneItem({
    required this.child,
    this.href,
    this.external = false,
    this.onNavigate,
    super.key,
  });
}

class Logo extends StatelessWidget {
  final Widget? icon;
  final String title;
  final String? subtitle, href;
  final ValueChanged<Uri>? onNavigate;
  const Logo({
    required this.title,
    this.icon,
    this.subtitle,
    this.href,
    this.onNavigate,
    super.key,
  });
  @override
  Widget build(BuildContext context) => ArcaneItem(
    href: href,
    onNavigate: onNavigate,
    child: Row(
      spacing: 10,
      children: [
        ?icon,
        Expanded(
          child: Collection(
            gap: 2,
            children: [
              Text(title, weight: FontWeight.bold, selectable: false),
              if (subtitle != null)
                Text(subtitle!, muted: true, selectable: false),
            ],
          ),
        ),
      ],
    ),
  );
}
