import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

void main() {
  test('named cards resolve backgrounds, outlines and shadows per theme', () {
    const elevated = Card.elevated(child: Text('Featured'));
    const flat = Card.flat(
      backgroundColor: Color(0xff123456),
      child: Text('Notes'),
    );
    const outline = Card.outlined(child: Text('Details'));
    const ghost = Card.ghost(child: Text('Aside'));
    const action = Card.interactive(
      href: 'https://example.org',
      child: Text('Link'),
    );
    expect(
      [elevated, flat, outline, ghost, action].map((c) => c.variant),
      CardVariant.values,
    );
    expect([elevated, flat, outline, ghost, action].map((c) => c.castsShadow), [
      true,
      false,
      false,
      false,
      true,
    ]);
    for (final theme in ArcaneTheme.presets) {
      expect(elevated.background(theme.colors), theme.colors.surface);
      expect(flat.background(theme.colors), 0xff123456);
      expect(outline.background(theme.colors), theme.colors.background);
      expect(outline.outlineWidth(theme), greaterThan(0));
      expect(ghost.background(theme.colors), 0);
      expect(ghost.outlineWidth(theme), 0);
    }
    expect(action.destination?.host, 'example.org');
    expect(
      () => Card.interactive(href: '/', onTap: () {}),
      throwsA(isA<AssertionError>()),
    );
  });
  test('explicit dimensions take precedence over expansion', () {
    const bounds = BoxConstraints.tight(212, 77);
    expect(
      (bounds.minWidth, bounds.maxWidth, bounds.minHeight, bounds.maxHeight),
      (212, 212, 77, 77),
    );
    const expanded = BoxConstraints.expand(height: 100);
    expect(
      (
        expanded.minWidth,
        expanded.maxWidth,
        expanded.minHeight,
        expanded.maxHeight,
      ),
      (double.infinity, double.infinity, 100, 100),
    );
    expect(
      const Image.network(
        'https://example.org',
        alt: '',
        width: 80,
        fillWidth: true,
      ).effectiveWidth,
      80,
    );
    expect(
      const Image(src: '/photo.png', alt: '', fillWidth: true).effectiveWidth,
      double.infinity,
    );
  });

  final messages = <String>[];
  final services = PlatformServices();
  final context = BuildContext(
    (_) => null,
    services: services,
    confirm: (_, _) async => false,
    notify: messages.add,
  );

  test(
    'cards and sidebar share destination and cancellation handling',
    () async {
      for (final value in [
        '',
        '//example.com',
        'file:///tmp/file',
        'data:,test',
        'http:',
        'custom:screen',
      ]) {
        expect(Card(href: value).destination, isNull);
        expect(ArcaneSidebarItem(label: 'Go', href: value).destination, isNull);
      }
      final destination = const Card(href: 'https://example.org/docs')
          .destination;
      expect(destination?.host, 'example.org');
      expect(linkAction(context, destination, 'Docs'), isNull);
      final calls = <Uri>[];
      services.register(Operation.open, (uri) {
        calls.add(uri);
        return const Result<void>.problem(ServiceStatus.cancelled);
      });
      linkAction(context, destination, 'Docs')!();
      await Future<void>.delayed(Duration.zero);
      expect(calls, [destination]);
      expect(messages, isEmpty);
      services.register(
        Operation.open,
        (_) => const Result<void>.problem(ServiceStatus.failure),
      );
      linkAction(context, destination, 'Docs')!();
      await Future<void>.delayed(Duration.zero);
      expect(messages, ['Could not open Docs']);
    },
  );

  test('card rows cap columns to the available items and breakpoint', () {
    final row = StatCardRow(
      cards: List.filled(6, const StatCard(label: 'Work', value: '1')),
      columns: 5,
    ).build(context) as ResponsiveGrid;
    expect(viewportWidths.map((w) => row.columns!.at(w.toDouble())), [
      1,
      1,
      2,
      2,
      4,
      5,
      5,
    ]);
    expect(
      (const PricingGrid(tiers: []).build(context) as StatCardRow).build(
        context,
      ),
      isA<SizedBox>(),
    );
  });

  test(
    'controlled stars expose one pressed value and preserve fractional labels',
    () {
      int? result;
      final row = RatingStars(
        rating: 2.5,
        interactive: true,
        onRatingChanged: (v) => result = v,
      ).build(context) as Wrap;
      final buttons = row.children.cast<Button>();
      expect(
        buttons.singleWhere((b) => b.pressed!).semanticLabel,
        'Rate 3 out of 5',
      );
      buttons.last.onPressed!();
      expect(result, 5);
      final readOnly = const RatingStars(rating: 2.5).build(context) as Icon;
      expect(readOnly.label, '2.5 out of 5 stars');
      expect(readOnly.glyph, '★★★☆☆');
    },
  );

  test('pricing overrides apply without losing tier features or specs', () {
    const tier = PricingTier(
      name: 'Studio',
      description: 'Group',
      features: ['Seats'],
      price: 3.5,
      currency: '£',
      period: 'week',
      ctaText: 'Select Studio',
    );
    final card = const PricingCard(
      tier: tier,
      title: 'New name',
      price: '£7',
      excludedFeatures: ['Hosting'],
      specs: [SpecEntry(label: 'Storage', value: '1 GB')],
    ).build(context) as Card;
    final children = (card.child! as Collection).children;
    expect(children.whereType<Text>().map((t) => t.data), [
      'New name',
      'Group',
      '✓ Seats',
      'Excluded: Hosting',
    ]);
    expect(
      children.whereType<Wrap>().single.children.cast<Text>().map(
        (t) => t.data,
      ),
      ['£7', '/week'],
    );
    expect(
      children.whereType<KeyValueTable>().single.rows.single.key,
      'Storage',
    );
    expect((children.last as Button).label, 'Select Studio');
  });
}
