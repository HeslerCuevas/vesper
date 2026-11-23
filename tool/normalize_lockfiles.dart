// Rewrites pub mirror URLs in every pubspec.lock back to https://pub.dev.
//
// The dev machine resolves packages through https://pub.flutter-io.cn because
// pub.dev resets TLS on its network (see .kiro/steering/tech.md). The mirror
// serves byte-identical archives, so the recorded sha256 hashes stay valid and
// CI keeps using the default pub.dev. Run before committing lockfiles:
//   dart tool/normalize_lockfiles.dart
import 'dart:io';

const _mirrors = ['https://pub.flutter-io.cn', 'https://pub-web.flutter-io.cn'];

void main() {
  var changed = 0;
  final skip = RegExp(r'[\\/](\.dart_tool|build|node_modules)[\\/]');
  for (final entity in Directory.current.listSync(recursive: true, followLinks: false)) {
    if (entity is! File || !entity.path.endsWith('pubspec.lock')) continue;
    if (skip.hasMatch(entity.path)) continue;
    final before = entity.readAsStringSync();
    var after = before;
    for (final mirror in _mirrors) {
      after = after.replaceAll('url: "$mirror"', 'url: "https://pub.dev"');
    }
    if (after != before) {
      entity.writeAsStringSync(after);
      changed++;
      stdout.writeln('normalized ${entity.path}');
    }
  }
  stdout.writeln('lockfiles normalized: $changed');
}
