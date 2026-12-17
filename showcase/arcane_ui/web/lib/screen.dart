import 'package:arcane_web/feedback_stub.dart'
    if (dart.library.js_interop) 'package:arcane_web/feedback_web.dart';
import 'package:arcane_app/app.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/jaspr.dart';

@client
class Screen extends StatelessComponent {
  const Screen({super.key});
  @override
  Component build(BuildContext context) {
    final slots = webSlots()
      ..register(
        hostMark,
        (text) => Component.element(
          tag: 'small',
          children: [Component.text('Jaspr · $text')],
        ),
      );
    final services = webServices();
    registerFeedback(services);
    return ArcaneApp(services: services, slots: slots, child: const Showcase());
  }
}
