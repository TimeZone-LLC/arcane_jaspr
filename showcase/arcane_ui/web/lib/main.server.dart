import 'package:jaspr/server.dart';
import 'package:arcane_web/screen.dart';
import 'package:arcane_web/main.server.options.dart';

void main() {
  Jaspr.initializeApp(options: defaultServerOptions);
  runApp(
    const Document(
      title: 'Arcane UI showcase',
      lang: 'en',
      head: [
        Component.element(
          tag: 'style',
          children: [Component.text('body{margin:0}')],
        ),
      ],
      meta: {
        'description':
            'Edit projects, explore controls and interact with Ascii scenes.',
      },
      body: Component.element(tag: 'main', children: [Screen()]),
    ),
  );
}
