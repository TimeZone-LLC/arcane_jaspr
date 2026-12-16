import 'package:arcane_jaspr/core/rendering/base/static_table_render_base.dart';

class AsciiStaticTable extends StaticTableRenderBase {
  const AsciiStaticTable(super.props, {super.key});

  @override
  String get classPrefix => 'ascii';

  @override
  Map<String, String> get containerStyles => const <String, String>{};

  @override
  Map<String, String> get tableStyles => const <String, String>{};

  @override
  Map<String, String> theadBaseStyles() => const <String, String>{};

  @override
  Map<String, String> headerCellStyles(String textAlign) => {
    'text-align': textAlign,
  };

  @override
  Map<String, String> rowStyles(int rowIndex) => const <String, String>{};
}

class AsciiKeyValueTable extends KeyValueTableRenderBase {
  const AsciiKeyValueTable(super.props, {super.key});

  @override
  String get classPrefix => 'ascii';

  @override
  Map<String, String> get containerStyles => const <String, String>{};

  @override
  String get dividerBorder => 'none';

  @override
  Map<String, String> get keyLeadingStyles => const <String, String>{};

  @override
  Map<String, String> get valueStyles => const <String, String>{};
}
