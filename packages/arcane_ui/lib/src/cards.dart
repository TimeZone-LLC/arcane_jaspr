import 'dart:convert';
import 'dart:typed_data';

import 'package:thumbhash/thumbhash.dart' as thumbhash;
import 'package:characters/characters.dart';
import 'package:arcane_ui/src/avatar.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/sidebar.dart';
import 'package:arcane_ui/src/structure.dart';
import 'package:arcane_ui/src/tables.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

class ArcaneStructuredCard extends StatelessWidget {
  final Widget? header, footer;
  final Widget body;
  final EdgeInsets? padding;
  final double? borderRadius;
  final bool border;
  final VoidCallback? onTap;

  const ArcaneStructuredCard({
    this.header,
    required this.body,
    this.footer,
    this.padding,
    this.borderRadius,
    this.border = true,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Card(
    border: border,
    borderRadius: borderRadius,
    onTap: onTap,
    padding: EdgeInsets.zero,
    child: Collection(
      gap: 0,
      children: [
        if (header != null) ...[
          Padding(padding: const EdgeInsets.all(16), child: header!),
          const ArcaneSeparator(),
        ],
        Padding(padding: padding ?? const EdgeInsets.all(16), child: body),
        if (footer != null) ...[
          const ArcaneSeparator(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: footer!,
          ),
        ],
      ],
    ),
  );
}

/// Image fitting modes in Arcane Jaspr declaration order.
enum BoxFit {
  contain,
  cover,
  fill,
  fitHeight,
  fitWidth,
  none,
  scaleDown;

  /// CSS object-fit fallback for hosts without axis-specific layout.
  String get css => switch (this) {
    fitHeight || fitWidth => 'contain',
    scaleDown => 'scale-down',
    _ => name,
  };
}

class CardImage extends Widget {
  final String imageUrl, alt;
  final String? srcset, thumbHash;
  final bool lazy;
  final double height;
  final BoxFit fit;
  const CardImage({
    required this.imageUrl,
    required this.alt,
    required this.height,
    required this.fit,
    this.srcset,
    this.thumbHash,
    this.lazy = false,
    super.key,
  }) : assert(height > 0 && height < double.infinity);

  /// Decode on demand in the mounted adapter, never on each layout pass.
  /// A missing or damaged optional preview must not hide the original image.
  Uint8List? decodePreview() {
    final encoded = thumbHash;
    if (encoded == null || encoded.isEmpty || encoded.length > 64) return null;
    try {
      final bytes = base64Decode(base64.normalize(encoded));
      if (bytes.length < 6 || (bytes[3] & 7) == 0) return null;
      return thumbhash.rgbaToBmp(thumbhash.thumbHashToRGBA(bytes));
    } on FormatException {
      return null;
    } on RangeError {
      // A truncated hash may not have all the coefficients in its header.
      return null;
    }
  }
}

/// Captions flow below the image so enlarged text never covers the subject.
class ArcaneImageCard extends StatelessWidget {
  final String imageUrl;
  final String? title, subtitle, alt;
  final Widget? overlay;
  final double? height, borderRadius;
  final VoidCallback? onTap;
  final BoxFit fit;
  const ArcaneImageCard({
    required this.imageUrl,
    this.title,
    this.subtitle,
    this.alt,
    this.overlay,
    this.height,
    this.borderRadius,
    this.onTap,
    this.fit = BoxFit.cover,
    super.key,
  }) : assert(
         onTap == null || title != null || subtitle != null || alt != null,
       );

  @override
  Widget build(BuildContext context) => Card(
    borderRadius: borderRadius,
    onTap: onTap,
    child: Collection(
      gap: 8,
      children: [
        CardImage(
          imageUrl: imageUrl,
          alt: alt ?? '',
          height: height ?? 180,
          fit: fit,
        ),
        if (title != null) Text(title!, weight: FontWeight.bold),
        if (subtitle != null) Text(subtitle!, muted: true),
        ?overlay,
      ],
    ),
  );
}

class FeatureCard extends StatelessWidget {
  final String title, description;
  final ArcaneGlyph? icon;
  final String? href, ctaText;
  final VoidCallback? onTap;
  final bool horizontal, isExternal, showCta;
  final Color? accentColor;

  const FeatureCard({
    required this.title,
    required this.description,
    this.icon,
    this.href,
    this.onTap,
    this.horizontal = false,
    this.accentColor,
    this.ctaText,
    this.isExternal = false,
    this.showCta = false,
    super.key,
  });

  const FeatureCard.accented({
    required String title,
    required String description,
    required ArcaneGlyph icon,
    required Color accentColor,
    String? href,
    VoidCallback? onTap,
    String? ctaText,
    bool isExternal = false,
    Key? key,
  }) : this(
         title: title,
         description: description,
         icon: icon,
         accentColor: accentColor,
         href: href,
         onTap: onTap,
         ctaText: ctaText,
         isExternal: isExternal,
         showCta: true,
         key: key,
       );

  @override
  Widget build(BuildContext context) {
    final detail = Collection(
      gap: 8,
      children: [
        if (!horizontal) ?icon,
        Text(
          title,
          size: FontSize.lg,
          weight: FontWeight.bold,
          selectable: false,
        ),
        if (description.isNotEmpty)
          Text(description, muted: true, selectable: false),
        if (showCta)
          Text(
            ctaText ?? (isExternal ? 'View Docs' : 'Learn More'),
            color: TextColor.accent,
            weight: FontWeight.bold,
            selectable: false,
          ),
      ],
    );
    return Card(
      href: href,
      onTap: href == null ? onTap : null,
      isExternal: isExternal,
      borderColor: accentColor,
      child: horizontal && icon != null
          ? Row(
              spacing: 12,
              children: [
                icon!,
                Expanded(child: detail),
              ],
            )
          : detail,
    );
  }
}

class IconCard extends StatelessWidget {
  final String title;
  final ArcaneGlyph icon;
  final String? subtitle, href;
  final VoidCallback? onTap;
  const IconCard({
    required this.title,
    required this.icon,
    this.subtitle,
    this.onTap,
    this.href,
    super.key,
  });

  @override
  Widget build(BuildContext context) => FeatureCard(
    title: title,
    description: subtitle ?? '',
    icon: icon,
    href: href,
    onTap: onTap,
    horizontal: true,
  );
}

Widget _cta(
  BuildContext context,
  String text,
  String? href,
  VoidCallback? action, {
  bool external = false,
}) {
  if (href == null) return Button(label: text, onPressed: action);
  final target = linkDestination(href);
  return NavigationAction(
    location: target,
    external: external,
    button: Button(label: text, onPressed: linkAction(context, target, text)),
  );
}

class CtaCard extends StatelessWidget {
  final ArcaneGlyph? icon;
  final String title, ctaText;
  final String? description, href;
  final VoidCallback? onTap;
  final double height;
  final Color? accentColor;
  final bool isExternal;
  const CtaCard({
    this.icon,
    required this.title,
    this.description,
    required this.ctaText,
    this.href,
    this.onTap,
    this.height = 420,
    this.accentColor,
    this.isExternal = false,
    super.key,
  }) : assert(height >= 0 && height < double.infinity);

  @override
  Widget build(BuildContext context) => Card(
    borderColor: accentColor,
    child: Container(
      constraints: BoxConstraints(minHeight: height),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ?icon,
          Text(
            title,
            weight: FontWeight.bold,
            size: FontSize.xl,
            textAlign: TextAlign.center,
          ),
          if (description != null)
            Text(description!, muted: true, textAlign: TextAlign.center),
          _cta(context, ctaText, href, onTap, external: isExternal),
        ],
      ),
    ),
  );
}

class StatCard extends StatelessWidget {
  final String label, value;
  final String? unit, trend, description;
  final ArcaneGlyph? icon;
  final bool trendPositive;
  final Widget? footer;
  final int? labelLines;
  const StatCard({
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.trend,
    this.trendPositive = true,
    this.description,
    this.footer,
    this.labelLines,
    super.key,
  }) : assert(labelLines == null || labelLines > 0);

  @override
  Widget build(BuildContext context) => Card(
    child: Collection(
      gap: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            ?icon,
            Expanded(
              child: Text(
                label,
                weight: FontWeight.bold,
                maxLines: labelLines,
                overflow: labelLines == null ? null : TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(value, size: FontSize.xl2, weight: FontWeight.bold),
            if (unit != null) Text(unit!),
          ],
        ),
        if (trend != null)
          Text(
            '${trendPositive ? "↑" : "↓"} $trend',
            color: trendPositive ? TextColor.success : TextColor.error,
          ),
        if (description != null) Text(description!, muted: true),
        ?footer,
      ],
    ),
  );
}

class StatCardRow extends StatelessWidget {
  final List<Widget> cards;
  final int columns;
  final double? gap;

  const StatCardRow({
    required this.cards,
    this.columns = 4,
    this.gap,
    super.key,
  }) : assert(columns > 0),
       assert(gap == null || (gap >= 0 && gap < double.infinity));

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();
    final count = columns.clamp(1, cards.length);
    return ResponsiveGrid(
      children: cards,
      spacing: gap ?? context.theme.gap,
      columns: Adaptive(
        compact: 1,
        medium: count.clamp(1, 2),
        expanded: count.clamp(1, 4),
        wide: count,
      ),
    );
  }
}

enum PricingCardVariant { compact, standard }

class SpecEntry {
  final String label, value;
  const SpecEntry({required this.label, required this.value});
}

class PricingTier {
  final String name, period, currency, description, ctaText;
  final double? price;
  final List<String> features;
  const PricingTier({
    required this.name,
    this.price,
    this.period = 'month',
    this.currency = r'$',
    required this.description,
    required this.features,
    this.ctaText = 'Get Started',
  });
}

class PricingCard extends StatelessWidget {
  final PricingTier? tier;
  final VoidCallback? onCtaPressed, onButtonClick;
  final String? title, subtitle, price, buttonLink;
  final String period, buttonText;
  final List<String> features, excludedFeatures;
  final List<SpecEntry>? specs;
  final PricingCardVariant variant;
  final ArcaneGlyph? icon;

  const PricingCard({
    this.tier,
    this.onCtaPressed,
    this.title,
    this.subtitle,
    this.price,
    this.period = '/month',
    this.features = const [],
    this.excludedFeatures = const [],
    this.specs,
    this.buttonText = 'Get Started',
    this.buttonLink,
    this.onButtonClick,
    this.variant = PricingCardVariant.standard,
    this.icon,
    super.key,
  });

  const PricingCard.compact({
    required String this.title,
    required String this.price,
    this.subtitle,
    this.period = '/month',
    this.features = const [],
    this.excludedFeatures = const [],
    this.specs,
    this.buttonText = 'Get Started',
    this.buttonLink,
    this.onButtonClick,
    this.icon,
    super.key,
  }) : tier = null,
       onCtaPressed = null,
       variant = PricingCardVariant.compact;

  @override
  Widget build(BuildContext context) {
    final name = title ?? tier?.name;
    final detail = subtitle ?? tier?.description;
    final amount =
        price ??
        (tier?.price == null ? null : '${tier!.currency}${tier!.price}');
    final interval = tier == null ? period : '/${tier!.period}';
    final included = features.isEmpty
        ? tier?.features ?? const <String>[]
        : features;
    final cta = buttonText == 'Get Started'
        ? tier?.ctaText ?? buttonText
        : buttonText;
    final compact = variant == PricingCardVariant.compact;
    return Card(
      padding: compact ? const EdgeInsets.all(12) : null,
      child: Collection(
        gap: compact ? 8 : 16,
        children: [
          ?icon,
          if (name != null)
            Text(name, weight: FontWeight.bold, size: FontSize.lg),
          if (amount != null && amount.isNotEmpty)
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Text(amount, weight: FontWeight.bold, size: FontSize.xl2),
                if (interval.isNotEmpty) Text(interval, muted: true),
              ],
            ),
          if (detail != null) Text(detail, muted: true),
          for (final feature in included) Text('✓ $feature'),
          for (final feature in excludedFeatures)
            Text(
              'Excluded: $feature',
              muted: true,
              decoration: TextDecoration.lineThrough,
            ),
          if (specs?.isNotEmpty ?? false)
            KeyValueTable(
              rows: [
                for (final entry in specs!)
                  KeyValueRow.text(entry.label, entry.value),
              ],
            ),
          _cta(context, cta, buttonLink, onButtonClick ?? onCtaPressed),
        ],
      ),
    );
  }
}

class PricingGrid extends StatelessWidget {
  final List<PricingTier> tiers;
  final ValueChanged<PricingTier>? onTierSelected;
  final int? columns;
  const PricingGrid({
    required this.tiers,
    this.onTierSelected,
    this.columns,
    super.key,
  }) : assert(columns == null || columns > 0);

  @override
  Widget build(BuildContext context) => StatCardRow(
    columns: columns ?? (tiers.isEmpty ? 1 : tiers.length),
    cards: [
      for (final tier in tiers)
        PricingCard(
          tier: tier,
          onCtaPressed: onTierSelected == null
              ? null
              : () => onTierSelected!(tier),
        ),
    ],
  );
}

class RatingStars extends StatelessWidget {
  final double rating, size;
  final int maxStars;
  final bool interactive;
  final ValueChanged<int>? onRatingChanged;
  const RatingStars({
    required this.rating,
    this.maxStars = 5,
    this.size = 16,
    this.interactive = false,
    this.onRatingChanged,
    super.key,
  }) : assert(maxStars > 0),
       assert(size > 0 && size < double.infinity),
       assert(rating >= 0 && rating <= maxStars);

  @override
  Widget build(BuildContext context) {
    final filled = rating.round().clamp(0, maxStars);
    final label = rating == rating.truncate()
        ? rating.toInt().toString()
        : rating.toString();
    if (!interactive) {
      return Icon(
        '★' * filled + '☆' * (maxStars - filled),
        label: '$label out of $maxStars stars',
        size: size,
        color: TextColor.star,
      );
    }
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (var i = 1; i <= maxStars; i++)
          Button.ghost(
            semanticLabel: 'Rate $i out of $maxStars',
            size: ButtonSize.sm,
            pressed: i == filled,
            child: Icon(
              i <= filled ? '★' : '☆',
              label: 'Rate $i out of $maxStars',
              color: TextColor.star,
              size: size,
            ),
            onPressed: onRatingChanged == null
                ? null
                : () => onRatingChanged!(i),
          ),
      ],
    );
  }
}

class TestimonialCard extends StatelessWidget {
  final String quote, authorName;
  final String? authorTitle, authorCompany, avatarUrl;
  final int? rating;
  final bool showQuotes, showRatingBadge, showAccentBorder;
  final Color? accentColor;
  const TestimonialCard({
    required this.quote,
    required this.authorName,
    this.authorTitle,
    this.authorCompany,
    this.avatarUrl,
    this.rating,
    this.showQuotes = true,
    this.showRatingBadge = false,
    this.showAccentBorder = false,
    this.accentColor,
    super.key,
  }) : assert(rating == null || (rating >= 0 && rating <= 5));

  @override
  Widget build(BuildContext context) {
    final detail = [?authorTitle, ?authorCompany].join(' · ');
    final words = authorName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    final initials = words.length < 2
        ? authorName
        : '${words.first.characters.first}${words.last.characters.first}';
    return Card(
      borderColor: showAccentBorder
          ? accentColor ?? Color(context.theme.colors.accent)
          : null,
      child: Collection(
        gap: 12,
        children: [
          if (rating != null)
            showRatingBadge
                ? Badge(label: '$rating out of 5 stars')
                : RatingStars(rating: rating!.toDouble()),
          Text(showQuotes ? '“$quote”' : quote),
          Row(
            spacing: 12,
            children: [
              ArcaneAvatar(
                imageUrl: avatarUrl,
                label: authorName,
                initials: initials,
              ),
              Expanded(
                child: Collection(
                  gap: 4,
                  children: [
                    Text(authorName, weight: FontWeight.bold),
                    if (detail.isNotEmpty) Text(detail, muted: true),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
