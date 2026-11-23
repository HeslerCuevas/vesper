// Shared helpers for .kiro/hooks command scripts.
// Dependency-free so `dart tool/hooks/<script>.dart` runs without `pub get`.
import 'dart:convert';
import 'dart:io';

/// Reads the hook event JSON from STDIN. Returns an empty map when STDIN is
/// empty, not JSON, or not attached (e.g. when a script is run by hand).
Future<Map<String, Object?>> readEvent() async {
  if (stdin.hasTerminal) return const {};
  try {
    final raw = await stdin.transform(utf8.decoder).join();
    if (raw.trim().isEmpty) return const {};
    final decoded = jsonDecode(raw);
    return decoded is Map<String, Object?> ? decoded : {'value': decoded};
  } on Object {
    return const {};
  }
}

const _pathKeys = {'path', 'file_path', 'filePath', 'file', 'paths', 'files', 'target'};

/// Collects every file path mentioned in the event under a path-like key,
/// at any depth. Falls back to `git diff --name-only HEAD` when none is found.
Future<List<String>> changedPaths(Map<String, Object?> event) async {
  final found = <String>{};
  void walk(Object? node, {bool pathContext = false}) {
    if (node is Map) {
      node.forEach((k, v) => walk(v, pathContext: _pathKeys.contains(k)));
    } else if (node is List) {
      for (final v in node) {
        walk(v, pathContext: pathContext);
      }
    } else if (node is String && pathContext && node.isNotEmpty) {
      found.add(node);
    }
  }

  walk(event);
  if (found.isNotEmpty) return found.map(normalize).toList();
  final r = await Process.run('git', ['diff', '--name-only', 'HEAD']);
  return (r.stdout as String)
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .map(normalize)
      .toList();
}

/// Repo-relative, forward-slash path.
String normalize(String p) {
  var path = p.replaceAll('\\', '/');
  final root = Directory.current.path.replaceAll('\\', '/');
  if (path.toLowerCase().startsWith('${root.toLowerCase()}/')) {
    path = path.substring(root.length + 1);
  }
  return path;
}

/// Walks up from [file] to the nearest directory holding a pubspec.yaml.
String? packageRootOf(String file) {
  var dir = File(file).absolute.parent;
  final repo = Directory.current.absolute.path;
  while (dir.path.length >= repo.length) {
    if (File('${dir.path}${Platform.pathSeparator}pubspec.yaml').existsSync()) {
      return dir.path;
    }
    if (dir.parent.path == dir.path) break;
    dir = dir.parent;
  }
  return null;
}

Never fail(String message, {int code = 1}) {
  stderr.writeln(message);
  exit(code);
}
