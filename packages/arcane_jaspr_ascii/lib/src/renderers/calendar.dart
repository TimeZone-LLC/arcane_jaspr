import 'package:arcane_jaspr/core/rendering/base/calendar_render_base.dart';

class AsciiCalendar extends CalendarRenderBase {
  const AsciiCalendar(super.props, {super.key});

  @override
  String get classes => 'arcane-calendar arcane-calendar--ascii';

  @override
  String get navButtonClasses => 'ascii-calendar-nav-btn';

  @override
  String get todayButtonClasses => 'ascii-calendar-today-btn';

  @override
  String get dayButtonClasses => 'ascii-calendar-day';

  @override
  Map<String, String> get rootStyles => const <String, String>{};
}
