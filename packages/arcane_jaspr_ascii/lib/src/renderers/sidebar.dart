import 'package:arcane_jaspr/core/rendering/base/sidebar_render_base.dart';

class AsciiSidebar extends SidebarRenderBase {
  const AsciiSidebar(super.props, {super.key});

  @override
  String get sidebarBaseClass => 'ascii-sidebar';

  @override
  String get footerClass => 'ascii-sidebar-footer';

  @override
  String get collapseButtonClass => 'ascii-button ascii-sidebar-collapse';
}

class AsciiSidebarItem extends SidebarItemRenderBase {
  const AsciiSidebarItem(super.props, {super.key});
}

class AsciiSidebarGroup extends SidebarGroupRenderBase {
  const AsciiSidebarGroup(super.props, {super.key});

  @override
  String get cssClass => 'ascii-sidebar-group';

  @override
  String get labelClass => 'ascii-sidebar-group-label';

  @override
  Map<String, String> get labelStyles => const <String, String>{};
}

class AsciiSidebarSubMenu extends SidebarSubMenuRenderBase {
  const AsciiSidebarSubMenu(super.props, {super.key});
}

class AsciiSidebarSection extends SidebarSectionRenderBase {
  const AsciiSidebarSection(super.props, {super.key});
}

class AsciiSidebarSeparator extends SidebarSeparatorRenderBase {
  const AsciiSidebarSeparator({super.key});

  @override
  String get cssClass => 'ascii-sidebar-separator';

  @override
  Map<String, String> get separatorStyles => const <String, String>{};
}
