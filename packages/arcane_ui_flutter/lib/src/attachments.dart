import 'dart:io';

import 'package:arcane_ui/arcane_ui.dart' show safeName;
import 'package:path_provider/path_provider.dart';

void validateAttachmentName(String name, {required bool windows}) {
  safeName(name);
  if (windows &&
      (RegExp(r'[<>"|?*]|[. ]$').hasMatch(name) ||
          RegExp(
            r'^(con|prn|aux|nul|conin\$|conout\$|com[1-9¹²³]|lpt[1-9¹²³]) *(\.|$)',
            caseSensitive: false,
          ).hasMatch(name))) {
    throw ArgumentError.value(name, 'name');
  }
}

// Host plugins also keep their own files in application support. Never use
// that directory as the attachment store, even as a fallback for reads.
Future<File> attachmentFile(String name, {required bool writing}) async {
  validateAttachmentName(name, windows: Platform.isWindows);
  final support = await getApplicationSupportDirectory();
  final dir = Directory.fromUri(support.uri.resolve('arcane-files'));
  if (writing) await dir.create(recursive: true);
  if (await FileSystemEntity.type(dir.path, followLinks: false) !=
      FileSystemEntityType.directory) {
    throw const FileSystemException('Attachment directory unavailable');
  }
  final file = File.fromUri(dir.uri.resolveUri(Uri(pathSegments: [name])));
  final type = await FileSystemEntity.type(file.path, followLinks: false);
  if (type != FileSystemEntityType.file &&
      !(writing && type == FileSystemEntityType.notFound)) {
    throw const FileSystemException('Attachment unavailable');
  }
  return file;
}

// An attachment may be opened after the picker or screen has been closed.
// Recheck the entry when the consumer actually requests bytes.
Stream<List<int>> readAttachment(String name) async* {
  final file = await attachmentFile(name, writing: false);
  yield* file.openRead();
}
