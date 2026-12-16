import 'package:jaspr/jaspr.dart';
import 'package:arcane_jaspr_ascii/src/art.dart';
import 'package:arcane_jaspr/core/rendering/base/dialog_render_base.dart';

class AsciiDialog extends DialogRenderBase {
  const AsciiDialog(super.props, {super.key});

  @override
  Component get ornament => const AsciiEdges(style: AsciiFrameStyle.heavy);

  @override
  String get themePrefix => 'ascii';

  @override
  Map<String, String> get overlayStyles => const <String, String>{};

  @override
  Map<String, String> get closeButtonStyles => const <String, String>{};

  static int _autoCounter = 0;

  @override
  String generateAutoId() {
    _autoCounter++;
    return 'ascii-dialog-$_autoCounter';
  }
}

class AsciiSheet extends SheetRenderBase {
  const AsciiSheet(super.props, {super.key});

  @override
  String get themePrefix => 'ascii';

  @override
  Map<String, String> get overlayBackdropStyles => const <String, String>{};

  @override
  String get dragHandleColor => 'var(--muted-foreground)';

  @override
  String get panelBorder => 'none';

  @override
  Map<String, String> get sheetCloseButtonStyles => const <String, String>{};

  static int _autoCounter = 0;

  @override
  String generateAutoId() {
    _autoCounter++;
    return 'ascii-sheet-$_autoCounter';
  }
}
