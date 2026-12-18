import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('Win95 checkmark has two strokes that join inside the disk', () {
    final theme = ArcaneTheme(
      'classic',
      columns: ArcaneTheme.grid,
      controls: const ControlConfig(buttonStyle: ButtonStyleId.win95),
      colors: Palette.fromSeed(const ThemeSeed(primary: 0xff2563eb)),
    );
    final face = AlertFace.resolve(
      theme,
      const ArcaneAlert.success(title: 'Published'),
    )!;
    final glyph = face.glyph as SizedBox;
    expect((glyph.width, glyph.height), (32, 32));
    final marks = (glyph.child as Stack).children.cast<Positioned>();
    final white = <(int, int)>{};
    for (final mark in marks) {
      final left = mark.left!, top = mark.top!;
      final right = left + mark.width!, bottom = top + mark.height!;
      for (final edge in [left, top, right, bottom]) {
        expect(edge, inInclusiveRange(0, 32));
        expect(edge, edge.roundToDouble());
      }
      if ((mark.child as Container).color!.value != 0xffffffff) continue;
      for (var y = top.toInt(); y < bottom; y++) {
        for (var x = left.toInt(); x < right; x++) {
          white.add((x, y));
        }
      }
    }
    // Tip, two separate arms, and the base of the check.
    expect(white, containsAll([(24, 6), (8, 12), (22, 12), (14, 24)]));
    expect(white, isNot(contains((14, 12))));
    for (var x = 6; x <= 20; x++) {
      expect(white, contains((x, 17)));
    }
  });

  test(
    'keyboard shortcuts retain literal plus keys and readable separators',
    () {
      expect(const ArcaneKbd('Escape').parts, ['Escape']);
      final shortcut = ArcaneKbd.shortcut(' Ctrl + Shift + P ');
      expect(shortcut.parts, ['Ctrl', 'Shift', 'P']);
      expect(shortcut.label, 'Ctrl + Shift + P');
      expect(ArcaneKbd.shortcut('Ctrl++').parts, ['Ctrl', '+']);
      expect(ArcaneKbd.shortcut('+').parts, ['+']);
      expect(const ArcaneKbd.combo(['G', 'H'], separator: '').label, 'G H');
      expect(
        const ArcaneKbd.combo(['G', 'H'], separator: 'then').label,
        'G then H',
      );
      expect(const ArcaneSpinner().diameter, 24);
      expect(const ArcaneLoadingSpinner().label, 'Loading');
    },
  );

  final context = BuildContext(
    (_) => null,
    services: PlatformServices(),
    confirm: (_, _) async => false,
    notify: (_) {},
  );
  test('field message references stay ordered and omit empty errors', () {
    const empty = ArcaneFieldError('   ');
    const errors = ArcaneFieldError.list(['Short', '', 'Short', 'Required']);
    const help = ArcaneFieldDescription('Use a short name.');
    const extra = ArcaneFieldDescription('Help', id: 'hint');
    const group = ArcaneFormField(
      controlId: 'review',
      children: [
        ArcaneFieldLabel('Review', required: true),
        ArcaneFieldContent(
          children: [
            TextInput(),
            empty,
            help,
            errors,
            extra,
            ArcaneFieldError('Check'),
          ],
        ),
      ],
    );
    final scope = group.scope('generated');
    expect(
      scope.describedBy,
      'review-description review-error hint review-error-2',
    );
    expect(scope.idOf(empty), isNull);
    expect(scope.idOf(errors), 'review-error');
    expect(scope.hint, 'Use a short name.\nShort\nRequired\nHelp\nCheck');
    expect(scope.invalid, isTrue);
    expect(scope.label!.required, isTrue);
    final clean = const ArcaneFormField(children: [empty]).scope('generated');
    expect(clean.invalid, isFalse);
    expect(clean.describedBy, isNull);
  });

  test('dismissing an alert persists until the message changes', () {
    var calls = 0;
    ArcaneAlert notice(String message) => ArcaneAlert.warning(
      message: message,
      dismissible: true,
      onDismiss: () => calls++,
    );
    final binding = StateBinding(
      notice('First'),
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final body = binding.build() as AlertBody;
    expect(body.alert.urgent, isTrue);
    body.dismiss!();
    body.dismiss!();
    binding.update(notice('First'));
    expect(calls, 1);
    expect(binding.build(), isA<SizedBox>());
    binding.update(notice('Second'));
    expect((binding.build() as AlertBody).alert.message, 'Second');
  });

  test(
    'default feedback text meets contrast targets across theme preferences',
    () {
      for (final theme in ArcaneTheme.presets) {
        for (final p in [
          theme.colors,
          theme.darkColors,
          theme.highContrastColors,
        ]) {
          for (final color in ColorVariant.values) {
            for (final variant in AlertStyle.values) {
              final colors = ArcaneAlert(
                color: color,
                variant: variant,
              ).resolve(p);
              expect(
                contrastRatio(colors.label, colors.background),
                greaterThanOrEqualTo(4.5),
                reason: '${theme.name} $color $variant',
              );
              expect(
                contrastRatio(colors.mark, colors.background),
                greaterThanOrEqualTo(4.5),
              );
            }
          }
          for (final variant in BadgeVariant.values) {
            for (final status in StatusType.values) {
              final badge = ArcaneStatusBadge(
                label: 'Ready',
                variant: variant,
                status: status,
              );
              final colors = badge.resolve(p);
              expect(
                contrastRatio(colors.label, colors.background),
                greaterThanOrEqualTo(4.5),
              );
              if (badge.hasDot) {
                expect(
                  contrastRatio(colors.mark, colors.background),
                  greaterThanOrEqualTo(3),
                );
              }
            }
          }
        }
      }
      expect(
        ArcaneStatusBadge.success('Done', icon: ArcaneIcon.check()).hasDot,
        isFalse,
      );
      expect(const ArcaneStatusBadge.infoSolid('Sync').hasDot, isFalse);
    },
  );

  test('a destructive decision has a safe first action and resolves once', () {
    final log = <String>[];
    final prompt = ArcaneConfirmDialog(
      title: 'Remove note?',
      message: 'The note will be deleted.',
      destructive: true,
      onConfirm: () => log.add('yes'),
      onCancel: () => log.add('no'),
    ).build(context);
    final binding = StateBinding(
      prompt as StatefulWidget,
      context,
      (change) => change(),
    );
    addTearDown(binding.dispose);
    final dialog = binding.build() as ArcaneDialog;
    final actions = dialog.actions!.cast<Button>();
    expect(actions.first.label, 'Cancel');
    expect(actions.last.variant, ButtonVariant.destructive);
    actions.first.onPressed!();
    actions.last.onPressed!();
    dialog.onClose!();
    expect(log, ['no']);
    expect((binding.build() as ArcaneDialog).isOpen, isFalse);
  });
  test('empty states keep both recovery actions and support every layout', () {
    const retry = Button(label: 'Retry');
    const cancel = Button(label: 'Cancel');
    final error = ArcaneEmptyState.error(
      action: retry,
      secondaryAction: cancel,
      variant: EmptyStateStyle.card,
    ).build(context) as Card;
    final column = error.child! as Column;
    expect((column.children.last as Wrap).children, [retry, cancel]);
    expect(ArcaneEmptyState.noData().build(context), isA<Padding>());
    expect(
      ArcaneEmptyState.offline(variant: EmptyStateStyle.compact).build(context),
      isA<Column>(),
    );
    expect(ArcaneEmptyState.noResults().icon!.name, 'search');
  });
}
