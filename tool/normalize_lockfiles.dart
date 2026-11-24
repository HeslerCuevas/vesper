// Switches the hosted URL recorded in every pubspec.lock between pub.dev and the
// local pub mirror.
//
// The dev machine resolves packages through https://pub.flutter-io.cn because
// pub.dev resets TLS on its network (see .kiro/steering/tech.md). The mirror
// serves byte-identical archives, so the recorded sha256 hashes stay valid and
// CI keeps using the default pub.dev.
//
//   dart tool/normalize_lockfiles.dart            # mirror -> pub.dev (before committing)
//   dart tool/normalize_lockfiles.dart --mirror   # pub.dev -> mirror (before `pub add/upgrade`)
import 'dart:io';

const _pubDev = 'https://pub.dev';
const _mirror = 'https://pub.flutter-io.cn';
const _mirrors = [_mirror, 'https://pub-web.flutter-io.cn'];

void main(List<String> args) {
  final toMirror = args.contains('--mirror');
  var changed = 0;
  final skip = RegExp(r'[\\/](\.dart_tool|build|node_modules)[\\/]');
  for (final entity in Directory.current.listSync(recursive: true, followLinks: false)) {
    if (entity is! File || !entity.path.endsWith('pubspec.lock')) continue;
    if (skip.hasMatch(entity.path)) continue;
    final before = entity.readAsStringSync();
    var after = before;
    if (toMirror) {
      after = after.replaceAll('url: "$_pubDev"', 'url: "$_mirror"');
    } else {
      for (final mirror in _mirrors) {
        after = after.replaceAll('url: "$mirror"', 'url: "$_pubDev"');
      }
    }
    if (after != before) {
      entity.writeAsStringSync(after);
      changed++;
      stdout.writeln('${toMirror ? 'mirrored' : 'normalized'} ${entity.path}');
    }
  }
  stdout.writeln('lockfiles ${toMirror ? 'mirrored' : 'normalized'}: $changed');
}
