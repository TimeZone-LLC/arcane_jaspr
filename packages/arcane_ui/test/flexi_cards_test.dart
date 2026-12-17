import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  final item = FlexiCardItem(
    icon: ArcaneIcon.save(),
    shortText: 'Save',
    longText: 'Keep draft',
  );
  final items = List.filled(3, item);
  test(
    'space is shared within each run and active cards keep their minimum',
    () {
      final group = ArcaneFlexiCards(items: items, gap: 20);
      expect(group.widths(1000, null), [320, 320, 320]);
      expect(group.widths(1000, 1), [280, 400, 280]);
      expect(group.widths(420, 1), [200, 200, 420]);
      expect(group.widths(155, 0), [155, 155, 155]);
      expect(group.widths(0, null), [0, 0, 0]);
      expect(const ArcaneFlexiCards(items: []).widths(800, 0), isEmpty);
      expect(ArcaneFlexiCardsSimple(items: items, gap: 20).widths(1000, 1), [
        320,
        320,
        320,
      ]);
    },
  );
  test('locked cards wrap and clamp at the parent width', () {
    final group = ArcaneFlexiCards(
      items: items,
      widthPreLock: 225,
      widthPostLock: 400,
      heightPreLock: 160,
      heightPostLock: 220,
    );
    expect(group.widths(800, 0), [400, 225, 225]);
    expect(group.widths(250, 1), [225, 250, 225]);
    expect(group.heightLock(false), 160);
    expect(group.heightLock(true), 220);
    final fixed = ArcaneFlexiCards(
      items: items,
      widthPreLock: 170,
      heightPreLock: 100,
    );
    expect(fixed.widths(720, 2), [200, 200, 200]);
    expect(fixed.heightLock(true), 100);
  });
  test('invalid sizes, weights and animation times are rejected', () {
    for (final invalid in [-1.0, double.nan, double.infinity]) {
      expect(
        () => ArcaneFlexiCards(items: items, gap: invalid),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => ArcaneFlexiCards(items: items, widthPreLock: invalid),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => ArcaneFlexiCards(items: items, expandedFlex: invalid),
        throwsA(isA<AssertionError>()),
      );
    }
    expect(
      () => ArcaneFlexiCards(items: items, minCardWidth: 0),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => ArcaneFlexiCards(items: items, transitionDuration: -1),
      throwsA(isA<AssertionError>()),
    );
  });
}
