import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'markdown_export_io.dart'
    if (dart.library.js_interop) 'markdown_export_web.dart'
    as platform;

/// Saves a compiled document as a `.md` file (spec 04, task 11.3): a download in the browser
/// (a blob and a link, through `package:web`), a save sheet on phones and desktops. Behind an
/// interface so tests need no browser and no file dialog.
abstract class MarkdownExporter {
  /// Saves [markdown] as [fileName]. False when the user cancelled.
  Future<bool> save({required String fileName, required String markdown});
}

class SystemMarkdownExporter implements MarkdownExporter {
  const SystemMarkdownExporter();

  @override
  Future<bool> save({required String fileName, required String markdown}) =>
      platform.saveMarkdownFile(fileName, markdown);
}

final markdownExporterProvider = Provider<MarkdownExporter>(
  (ref) => const SystemMarkdownExporter(),
);

/// The file name of a document: "Vesper outline 2026-11-30.md".
String markdownFileName(String modeName, DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  final local = now.toLocal();
  return 'Vesper $modeName ${local.year}-${two(local.month)}-${two(local.day)}.md';
}
