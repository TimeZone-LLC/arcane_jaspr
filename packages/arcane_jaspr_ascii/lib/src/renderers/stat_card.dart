import 'package:arcane_jaspr/core/rendering/base/stat_card_render_base.dart';

class AsciiStatCard extends StatCardRenderBase {
  const AsciiStatCard(super.props, {super.key});

  @override
  String get cssClass => 'ascii-stat-card';
}

class AsciiStatCardRow extends StatCardRowRenderBase {
  const AsciiStatCardRow(super.props, {super.key});

  @override
  String get cssClass => 'ascii-stat-card-row';
}
