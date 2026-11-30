import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'url_opener_stub.dart' if (dart.library.js_interop) 'url_opener_web.dart' as platform;

/// What happened when the user asked to open a link.
enum UrlOpenResult {
  /// Opened in a new browser tab, without a reference back to Vesper (`noopener`).
  opened,

  /// This platform has no way to open a browser from here, so the address was copied.
  copied,

  /// Refused: only `http` and `https` addresses ever open.
  refused,
}

/// Opens a link outside the app, behind an interface so tests need no browser.
///
/// Only `http` and `https` are accepted. Anything else (`javascript:`, `data:`, `file:`)
/// is refused, whatever a digested page claimed its links were.
abstract class UrlOpener {
  Future<UrlOpenResult> open(String url);
}

/// Whether [url] is an address Vesper will open.
bool isSafeWebUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
}

/// A new tab on the web. Elsewhere the address goes to the clipboard: opening a browser
/// takes a platform package the approved list does not include yet.
class SystemUrlOpener implements UrlOpener {
  const SystemUrlOpener();

  @override
  Future<UrlOpenResult> open(String url) async {
    if (!isSafeWebUrl(url)) return UrlOpenResult.refused;
    if (platform.openInNewTab(url.trim())) return UrlOpenResult.opened;
    await Clipboard.setData(ClipboardData(text: url.trim()));
    return UrlOpenResult.copied;
  }
}

final urlOpenerProvider = Provider<UrlOpener>((ref) => const SystemUrlOpener());
