import 'package:arcane_jaspr/core/rendering/base/testimonial_card_render_base.dart';

class AsciiTestimonialCard extends TestimonialCardRenderBase {
  const AsciiTestimonialCard(super.props, {super.key});

  @override
  String get cssClass => 'ascii-testimonial-card';
}

class AsciiRatingStarsSimple extends RatingStarsSimpleRenderBase {
  const AsciiRatingStarsSimple(super.props, {super.key});

  @override
  String get cssClass => 'ascii-rating-stars';
}
