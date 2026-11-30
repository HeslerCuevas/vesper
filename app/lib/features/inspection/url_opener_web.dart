import 'package:web/web.dart' as web;

/// A new tab that cannot reach back into Vesper (`noopener`) or leak the referrer.
bool openInNewTab(String url) {
  web.window.open(url, '_blank', 'noopener,noreferrer');
  return true;
}
