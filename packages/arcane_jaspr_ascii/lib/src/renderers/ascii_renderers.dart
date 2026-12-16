import 'package:jaspr/jaspr.dart';
import 'package:jaspr/dom.dart' as dom;

import 'package:arcane_jaspr/core/renderers.dart';

import 'package:arcane_jaspr_ascii/src/renderers/accordion.dart';
import 'package:arcane_jaspr_ascii/src/renderers/alert.dart';
import 'package:arcane_jaspr_ascii/src/renderers/aspect_ratio.dart';
import 'package:arcane_jaspr_ascii/src/renderers/avatar.dart';
import 'package:arcane_jaspr_ascii/src/renderers/breadcrumbs.dart';
import 'package:arcane_jaspr_ascii/src/renderers/button.dart';
import 'package:arcane_jaspr_ascii/src/renderers/button_panel.dart';
import 'package:arcane_jaspr_ascii/src/renderers/calendar.dart';
import 'package:arcane_jaspr_ascii/src/renderers/card.dart';
import 'package:arcane_jaspr_ascii/src/renderers/cta_card.dart';
import 'package:arcane_jaspr_ascii/src/renderers/feature_card.dart';
import 'package:arcane_jaspr_ascii/src/renderers/pricing_card.dart';
import 'package:arcane_jaspr_ascii/src/renderers/gallery.dart';
import 'package:arcane_jaspr_ascii/src/renderers/stat_card.dart';
import 'package:arcane_jaspr_ascii/src/renderers/testimonial_card.dart';
import 'package:arcane_jaspr_ascii/src/renderers/chart.dart';
import 'package:arcane_jaspr_ascii/src/renderers/check_list.dart';
import 'package:arcane_jaspr_ascii/src/renderers/checkbox.dart';
import 'package:arcane_jaspr_ascii/src/renderers/command.dart';
import 'package:arcane_jaspr_ascii/src/renderers/confirm_dialog.dart';
import 'package:arcane_jaspr_ascii/src/renderers/context_menu.dart';
import 'package:arcane_jaspr_ascii/src/renderers/cycle_button.dart';
import 'package:arcane_jaspr_ascii/src/renderers/data_table.dart';
import 'package:arcane_jaspr_ascii/src/renderers/date_picker.dart';
import 'package:arcane_jaspr_ascii/src/renderers/direction.dart';
import 'package:arcane_jaspr_ascii/src/renderers/dialog.dart';
import 'package:arcane_jaspr_ascii/src/renderers/disclosure.dart';
import 'package:arcane_jaspr_ascii/src/renderers/dropdown_menu.dart';
import 'package:arcane_jaspr_ascii/src/renderers/drawer.dart';
import 'package:arcane_jaspr_ascii/src/renderers/empty_state.dart';
import 'package:arcane_jaspr_ascii/src/renderers/field_wrapper.dart';
import 'package:arcane_jaspr_ascii/src/renderers/flexi_cards.dart';
import 'package:arcane_jaspr_ascii/src/renderers/floating.dart';
import 'package:arcane_jaspr_ascii/src/renderers/flow.dart';
import 'package:arcane_jaspr_ascii/src/renderers/form.dart';
import 'package:arcane_jaspr_ascii/src/renderers/gutter.dart';
import 'package:arcane_jaspr_ascii/src/renderers/item.dart';
import 'package:arcane_jaspr_ascii/src/renderers/kbd.dart';
import 'package:arcane_jaspr_ascii/src/renderers/menubar.dart';
import 'package:arcane_jaspr_ascii/src/renderers/native_select.dart';
import 'package:arcane_jaspr_ascii/src/renderers/otp_input.dart';
import 'package:arcane_jaspr_ascii/src/renderers/pagination.dart';
import 'package:arcane_jaspr_ascii/src/renderers/progress.dart';
import 'package:arcane_jaspr_ascii/src/renderers/radio_group.dart';
import 'package:arcane_jaspr_ascii/src/renderers/resizable.dart';
import 'package:arcane_jaspr_ascii/src/renderers/scroll_area.dart';
import 'package:arcane_jaspr_ascii/src/renderers/scroll_rail.dart';
import 'package:arcane_jaspr_ascii/src/renderers/select.dart';
import 'package:arcane_jaspr_ascii/src/renderers/separator.dart';
import 'package:arcane_jaspr_ascii/src/renderers/sidebar.dart';
import 'package:arcane_jaspr_ascii/src/renderers/slider.dart';
import 'package:arcane_jaspr_ascii/src/renderers/slot_counter.dart';
import 'package:arcane_jaspr_ascii/src/renderers/spec_row.dart';
import 'package:arcane_jaspr_ascii/src/renderers/static_table.dart';
import 'package:arcane_jaspr_ascii/src/renderers/status_badge.dart';
import 'package:arcane_jaspr_ascii/src/renderers/tabs.dart';
import 'package:arcane_jaspr_ascii/src/renderers/text_area.dart';
import 'package:arcane_jaspr_ascii/src/renderers/text_input.dart';
import 'package:arcane_jaspr_ascii/src/renderers/time_picker.dart';
import 'package:arcane_jaspr_ascii/src/renderers/toast.dart';
import 'package:arcane_jaspr_ascii/src/renderers/toggle_group.dart';
import 'package:arcane_jaspr_ascii/src/renderers/toggle_switch.dart';
import 'package:arcane_jaspr_ascii/src/renderers/skeleton.dart';
import 'package:arcane_jaspr_ascii/src/renderers/promo/promo.dart';

class AsciiRenderers extends ComponentRenderers with TextAreaRendererContract {
  const AsciiRenderers();

  @override
  Component button(ButtonProps props) => AsciiButton(props);

  @override
  Component textInput(TextInputProps props) => AsciiTextInput(props);

  @override
  Component textArea(TextAreaProps props) => AsciiTextArea(props);

  @override
  Component card(CardProps props) => AsciiCard(props);

  @override
  Component gallery(GalleryProps props) => AsciiGallery(props);

  @override
  Component statCard(StatCardProps props) => AsciiStatCard(props);

  @override
  Component statCardRow(StatCardRowProps props) => AsciiStatCardRow(props);

  @override
  Component featureCard(FeatureCardProps props) => AsciiFeatureCard(props);

  @override
  Component iconCard(IconCardProps props) => AsciiIconCard(props);

  @override
  Component ctaCard(CTACardProps props) => AsciiCtaCard(props);

  @override
  Component testimonialCard(TestimonialCardProps props) =>
      AsciiTestimonialCard(props);

  @override
  Component ratingStarsSimple(RatingStarsSimpleProps props) =>
      AsciiRatingStarsSimple(props);

  @override
  Component pricingCard(PricingCardProps props) => AsciiPricingCard(props);

  @override
  Component pricingGrid(PricingGridProps props) => AsciiPricingGrid(props);

  @override
  Component chart(ChartProps props) => AsciiChart(props);

  @override
  Component alert(AlertProps props) => AsciiAlert(props);

  @override
  Component avatar(AvatarProps props) => AsciiAvatar(props);

  @override
  Component progress(ProgressProps props) => AsciiProgress(props);

  @override
  Component circularProgress(CircularProgressProps props) =>
      AsciiCircularProgress(props);

  @override
  Component loadingSpinner(LoadingSpinnerProps props) =>
      AsciiLoadingSpinner(props);

  @override
  Component skeleton(SkeletonProps props) => AsciiSkeleton(props);

  @override
  Component checkbox(CheckboxProps props) => AsciiCheckbox(props);

  @override
  Component toggleSwitch(ToggleSwitchProps props) => AsciiToggleSwitch(props);

  @override
  Component slider(SliderProps props) => AsciiSlider(props);

  @override
  Component tabs(TabsProps props) => AsciiTabs(props);

  @override
  Component tabBar(TabBarProps props) => AsciiTabBar(props);

  @override
  Component breadcrumbs(BreadcrumbsProps props) => AsciiBreadcrumbs(props);

  @override
  Component sidebar(SidebarProps props) => AsciiSidebar(props);

  @override
  Component sidebarItem(SidebarItemProps props) => AsciiSidebarItem(props);

  @override
  Component sidebarGroup(SidebarGroupProps props) => AsciiSidebarGroup(props);

  @override
  Component sidebarSubMenu(SidebarSubMenuProps props) =>
      AsciiSidebarSubMenu(props);

  @override
  Component sidebarSection(SidebarSectionProps props) =>
      AsciiSidebarSection(props);

  @override
  Component sidebarExpanded(List<Component> children) => dom.div(
    classes: 'ascii-sidebar-expanded-only',
    styles: const dom.Styles(
      raw: <String, String>{
        'display': 'var(--sidebar-expanded-display, block)',
      },
    ),
    children,
  );

  @override
  Component sidebarCollapsed(List<Component> children) => dom.div(
    classes: 'ascii-sidebar-collapsed-only',
    styles: const dom.Styles(
      raw: <String, String>{
        'display': 'var(--sidebar-collapsed-display, none)',
      },
    ),
    children,
  );

  @override
  Component sidebarSeparator() => const AsciiSidebarSeparator();

  @override
  Component dialog(DialogProps props) => AsciiDialog(props);

  @override
  Component sheet(SheetProps props) => AsciiSheet(props);

  @override
  Component drawer(DrawerProps props) => AsciiDrawer(props);

  @override
  Component toast(ToastProps props) => AsciiToast(props);

  @override
  Component toastContainer(ToastContainerProps props) =>
      AsciiToastContainer(props);

  @override
  Component floating(FloatingProps props) => AsciiFloating(props);

  @override
  Component radioGroup<T>(RadioGroupProps<T> props) =>
      AsciiRadioGroup<T>(props);

  @override
  Component select<T>(SelectProps<T> props) => AsciiSelect<T>(props);

  @override
  Component separator(SeparatorProps props) => AsciiSeparator(props);

  @override
  Component accordion(AccordionProps props) => AsciiAccordion(props);

  @override
  Component pagination(PaginationProps props) => AsciiPagination(props);

  @override
  Component emptyState(EmptyStateProps props) => AsciiEmptyState(props);

  @override
  Component statusBadge(StatusBadgeProps props) => AsciiStatusBadge(props);

  @override
  Component row(RowProps props) => AsciiRow(props);

  @override
  Component column(ColumnProps props) => AsciiColumn(props);

  @override
  Component center(CenterProps props) => AsciiCenter(props);

  @override
  Component spacer(SpacerProps props) => AsciiSpacer(props);

  @override
  Component expanded(ExpandedProps props) => AsciiExpanded(props);

  @override
  Component sizedBox(SizedBoxProps props) => AsciiSizedBox(props);

  @override
  Component flow(FlowProps props) => AsciiFlow(props);

  @override
  Component direction(DirectionProps props) => AsciiDirection(props);

  @override
  Component gap(GapProps props) => AsciiGap(props);

  @override
  Component buttonPanel(ButtonPanelProps props) => AsciiButtonPanel(props);

  @override
  Component toolbar(ToolbarProps props) => AsciiToolbar(props);

  @override
  Component buttonGroup(ButtonGroupProps props) => AsciiButtonGroup(props);

  @override
  Component aspectRatio(AspectRatioProps props) => AsciiAspectRatio(props);

  @override
  Component gutter(GutterProps props) => AsciiGutter(props);

  @override
  Component paddingWrapper(PaddingWrapperProps props) =>
      AsciiPaddingWrapper(props);

  @override
  Component fieldWrapper(FieldWrapperProps props) => AsciiFieldWrapper(props);

  @override
  Component formSection(FormSectionProps props) => AsciiFormSection(props);

  @override
  Component form(FormProps props) => AsciiForm(props);

  @override
  Component inputGroup(InputGroupProps props) => AsciiInputGroup(props);

  @override
  Component resizable(ResizableProps props) => AsciiResizable(props);

  @override
  Component item(ItemProps props) => AsciiItem(props);

  @override
  Component flexiCards(FlexiCardsProps props) => AsciiFlexiCards(props);

  @override
  Component flexiCardsSimple(FlexiCardsSimpleProps props) =>
      AsciiFlexiCardsSimple(props);

  @override
  Component checkItem(CheckItemProps props) => AsciiCheckItem(props);

  @override
  Component checkList(CheckListProps props) => AsciiCheckList(props);

  @override
  Component featureRow(FeatureRowProps props) => AsciiFeatureRow(props);

  @override
  Component specRow(SpecRowProps props) => AsciiSpecRow(props);

  @override
  Component calendar(CalendarProps props) => AsciiCalendar(props);

  @override
  Component command(CommandProps props) => AsciiCommand(props);

  @override
  Component confirmDialog(ConfirmDialogProps props) =>
      AsciiConfirmDialog(props);

  @override
  Component alertDialog(AlertDialogProps props) => AsciiAlertDialog(props);

  @override
  Component contextMenu(ContextMenuProps props) => AsciiContextMenu(props);

  @override
  Component cycleButton<T>(CycleButtonProps<T> props) =>
      AsciiCycleButton<T>(props);

  @override
  Component toggleButton(ToggleButtonProps props) => AsciiToggleButton(props);

  @override
  Component dataTable<T>(DataTableProps<T> props) => AsciiDataTable<T>(props);

  @override
  Component datePicker(DatePickerProps props) => AsciiDatePicker(props);

  @override
  Component disclosure(DisclosureProps props) => AsciiDisclosure(props);

  @override
  Component disclosureGroup(DisclosureGroupProps props) =>
      AsciiDisclosureGroup(props);

  @override
  Component dropdownMenu(DropdownMenuProps props) => AsciiDropdownMenu(props);

  @override
  Component kbd(KbdProps props) => AsciiKbd(props);

  @override
  Component menubar(MenubarProps props) => AsciiMenubar(props);

  @override
  Component nativeSelect(NativeSelectProps props) => AsciiNativeSelect(props);

  @override
  Component otpInput(OtpInputProps props) => AsciiOtpInput(props);

  @override
  Component scrollArea(ScrollAreaProps props) => AsciiScrollArea(props);

  @override
  Component scrollRail(ScrollRailProps props) => AsciiScrollRail(props);

  @override
  Component scrollRailLayout(ScrollRailLayoutProps props) =>
      AsciiScrollRailLayout(props);

  @override
  Component virtualScroll<T>(VirtualScrollProps<T> props) =>
      AsciiVirtualScroll<T>(props);

  @override
  Component slotCounter(SlotCounterProps props) => AsciiSlotCounter(props);

  @override
  Component slotCounterRow(SlotCounterRowProps props) =>
      AsciiSlotCounterRow(props);

  @override
  Component slotCounterCard(SlotCounterCardProps props) =>
      AsciiSlotCounterCard(props);

  @override
  Component staticTable(StaticTableProps props) => AsciiStaticTable(props);

  @override
  Component keyValueTable(KeyValueTableProps props) =>
      AsciiKeyValueTable(props);

  @override
  Component timePicker(TimePickerProps props) => AsciiTimePicker(props);

  @override
  Component toggleGroup(ToggleGroupProps props) => AsciiToggleGroup(props);

  @override
  Component topAnnouncementBar(TopAnnouncementBarProps props) =>
      AsciiTopAnnouncementBar(props);

  @override
  Component inlineHeroBanner(InlineHeroBannerProps props) =>
      AsciiInlineHeroBanner(props);
}
