import 'dart:io';
import 'dart:math' as math;

import 'package:arcane_ui_theme/arcane_ui_theme.dart';

String hex(int color) =>
    '#${(color & 0xffffff).toRadixString(16).padLeft(6, '0')}';

String row(Iterable<Object> values) => values
    .map((value) => '"${value.toString().replaceAll('"', '""')}"')
    .join(',');

String matrix() {
  final issues = validateThemes(ArcaneTheme.presets);
  if (issues.isNotEmpty) throw StateError(issues.join('\n'));
  final lines = <String>[
    'theme,status,mode,style,font,background,surface,ink,muted,accent,on_accent,minimum_text_contrast,minimum_button_contrast,target_px,standard_ms,reduced_ms,compact_columns,medium_columns,expanded_columns,wide_columns,compact_inset,medium_inset,expanded_inset,wide_inset,progress_ink,progress_track,minimum_progress_contrast',
  ];
  for (final preset in ArcaneTheme.presets) {
    for (final (mode, dark, contrast) in [
      ('default', false, false),
      ('dark', true, false),
      ('high contrast', false, true),
      ('dark with high contrast', true, true),
    ]) {
      final t = preset.preferences(dark: dark, highContrast: contrast);
      final p = t.colors;
      final text = [
        for (final fg in [p.ink, p.muted])
          for (final bg in [p.background, p.surface]) contrastRatio(fg, bg),
      ].reduce(math.min);
      final controls = ButtonVariant.values
          .map((v) => contrastRatio(p.foreground(v), p.fill(v)))
          .reduce(math.min);
      const widths = [320.0, 600.0, 1024.0, 1440.0];
      lines.add(
        row([
          t.name,
          'preview',
          mode,
          t.surfaceStyle.name,
          t.font,
          ...[
            p.background,
            p.surface,
            p.ink,
            p.muted,
            p.accent,
            p.onAccent,
          ].map(hex),
          text.toStringAsFixed(2),
          controls.toStringAsFixed(2),
          t.targetSize,
          t.motionDuration.inMilliseconds,
          t.preferences(reduceMotion: true).motionDuration.inMilliseconds,
          ...widths.map(t.columns.at),
          ...widths.map(t.inset.at),
          hex(p.progressInk(p.accent)),
          hex(p.progressTrack),
          p.progressContrast(p.progressInk(p.accent)).toStringAsFixed(2),
        ]),
      );
    }
  }
  return '${lines.join('\n')}\n';
}

void main(List<String> args) {
  final output = File.fromUri(
    Platform.script.resolve('../../../doc/arcane_ui/themes.csv'),
  );
  final data = matrix();
  if (args.isEmpty) {
    output.writeAsStringSync(data);
  } else if (args.length == 1 && args.single == '--check') {
    if (!output.existsSync() || output.readAsStringSync() != data) {
      throw StateError(
        'Regenerate themes.csv with dart run tool/matrix.dart from packages/arcane_ui_theme.',
      );
    }
  } else {
    throw ArgumentError('Usage: dart run tool/matrix.dart [--check]');
  }
  stdout.writeln(
    'Verified ${ArcaneTheme.presets.length} preview themes and all preferences.',
  );
}
