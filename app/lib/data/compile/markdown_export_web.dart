import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// The browser: a blob of the text and a link that is clicked once, then dropped, so the file
/// downloads with its name and nothing leaves the page.
Future<bool> saveMarkdownFile(String fileName, String markdown) async {
  final blob = web.Blob(
    [markdown.toJS].toJS,
    web.BlobPropertyBag(type: 'text/markdown;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body!.append(link);
  link.click();
  link.remove();
  web.URL.revokeObjectURL(url);
  return true;
}
