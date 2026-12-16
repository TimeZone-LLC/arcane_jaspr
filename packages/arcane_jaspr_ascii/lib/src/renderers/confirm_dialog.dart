import 'package:arcane_jaspr/component/view/icon.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/props/button_props.dart';
import 'package:arcane_jaspr/core/props/dialog_props.dart';
import 'package:arcane_jaspr/core/rendering/base/confirm_dialog_render_base.dart';
import 'package:arcane_jaspr_ascii/src/renderers/button.dart';
import 'package:arcane_jaspr_ascii/src/renderers/dialog.dart';

class AsciiConfirmDialog extends ConfirmDialogRenderBase {
  const AsciiConfirmDialog(super.props, {super.key});

  @override
  Component buildDialog(DialogProps props) => AsciiDialog(props);

  @override
  Component buildButton(ButtonProps props) => AsciiButton(props);

  @override
  double get maxWidth => 420;

  @override
  String get contentClass => 'ascii-confirm-dialog-content';

  @override
  String get contentGap => '1.25rem';

  @override
  String get messageFontSize => '0.9375rem';

  @override
  Component get defaultIcon => props.destructive
      ? ArcaneIcon.triangleAlert(size: IconSize.xl)
      : ArcaneIcon.info(size: IconSize.xl);

  @override
  Component buildIcon(Component icon, bool destructive) => dom.div(
    classes: 'ascii-confirm-dialog-icon',
    styles: const dom.Styles(
      raw: <String, String>{
        'display': 'inline-flex',
        'align-items': 'center',
        'justify-content': 'center',
        'width': '3rem',
        'height': '3rem',
        'font-size': '1.5rem',
      },
    ),
    <Component>[icon],
  );
}

class AsciiAlertDialog extends AlertDialogRenderBase {
  const AsciiAlertDialog(super.props, {super.key});

  @override
  Component buildDialog(DialogProps props) => AsciiDialog(props);

  @override
  Component buildButton(ButtonProps props) => AsciiButton(props);

  @override
  double get maxWidth => 420;

  @override
  String get contentGap => '1.25rem';

  @override
  String get messageFontSize => '0.9375rem';

  @override
  Component get defaultIcon => ArcaneIcon.info(size: IconSize.xl);

  @override
  Component buildIcon(Component icon) => dom.div(
    classes: 'ascii-confirm-dialog-icon',
    styles: const dom.Styles(
      raw: <String, String>{
        'display': 'inline-flex',
        'align-items': 'center',
        'justify-content': 'center',
        'width': '3rem',
        'height': '3rem',
        'font-size': '1.5rem',
      },
    ),
    <Component>[icon],
  );
}
