import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('each marker has a distinct Lucide glyph', () {
    expect(CheckStyle.values.map((icon) => icon.glyph.name), [
      'check',
      'dot',
      'arrowRight',
      'plus',
      'star',
    ]);
  });

  test('checklist rows retain order, duplicates and overrides', () {
    const list = ArcaneCheckList(
      items: ['A', 'B', 'A'],
      icon: CheckStyle.plus,
      iconColor: Color(0xff123456),
      textColor: Color(0xff456789),
      fontSize: 17,
      itemGap: 3,
      listGap: 14,
      alignItems: CrossAxisAlignment.end,
    );
    expect(list.rows.map((row) => row.text), list.items);
    for (final row in list.rows) {
      expect(row.icon, list.icon);
      expect(row.fontSize, 17);
      expect(row.iconColor, list.iconColor);
      expect(row.textColor, list.textColor);
      expect(row.gap, 3);
    }
    expect(
      () => ArcaneCheckList(items: const [], fontSize: 0),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => ArcaneCheckItem(text: 'Note', gap: -1),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => ArcaneFeatureRow(feature: 'Notes', iconSize: 0),
      throwsA(isA<AssertionError>()),
    );
  });

  test('changing feature availability preserves its other fields', () {
    const feature = ArcaneFeatureRow(
      feature: 'Reports',
      iconSize: 22,
      excludedColor: Color(0xff773311),
      tooltip: 'Pro only',
    );
    final copy = feature.copyWith(included: false, circularIcon: false);
    expect(feature.included, isTrue);
    expect(copy.included, isFalse);
    expect(copy.feature, feature.feature);
    expect(copy.excludedColor, feature.excludedColor);
    expect(copy.tooltip, feature.tooltip);
    expect(copy.iconSize, feature.iconSize);
    expect(copy.strikethrough, isTrue);
    expect(copy.circularIcon, isFalse);
  });
}
