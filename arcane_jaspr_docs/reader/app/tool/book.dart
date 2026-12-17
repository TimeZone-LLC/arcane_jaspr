import 'dart:io';
import 'dart:isolate';

import 'package:arcane_lexicon_core/compiler.dart';

/// The pinned Git dependency includes the Lexicon example alongside the package.
Future<void> main(List<String> args) async {
  final package = await Isolate.resolvePackageUri(
    Uri.parse('package:arcane_lexicon_core/compiler.dart'),
  );
  final app = File.fromUri(Platform.script).parent.parent;
  final lexicon = File.fromUri(package!).parent.parent.parent.parent;
  final book = compileBook({
    'jaspr': Directory.fromUri(
      app.uri.resolve('../../arcane_jaspr_docs_web/content/'),
    ),
    'lexicon': Directory.fromUri(lexicon.uri.resolve('example/content/')),
  });
  final target = File.fromUri(app.uri.resolve('lib/book.dart'));
  final source = generateBook(book);
  if (args.contains('--check')) {
    if (!target.existsSync() || target.readAsStringSync() != source) {
      throw StateError('Run dart run tool/book.dart to refresh the reader.');
    }
  } else {
    target.writeAsStringSync(source);
  }
  stdout.writeln('Indexed ${book.pages.length} documentation pages.');
}
