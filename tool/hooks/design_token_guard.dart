// PostFileSave on app/lib/**.dart: raw colors belong only in app/lib/theme/.
import 'dart:io';

import '_hook_io.dart';

final _rawColor = RegExp(
  r'\bColor\(\s*0x[0-9A-Fa-f]{6,8}\s*\)|\bColor\.fromARGB\(|\bColor\.fromRGBO\(',
);
final _materialColor = RegExp(r'\bColors\.(?!transparent\b)[a-zA-Z]+');

Future<void> main() async {
  final files = (await changedPaths(await readEvent()))
      .where((p) => p.startsWith('app/lib/') && p.endsWith('.dart'))
      .where((p) => !p.startsWith('app/lib/theme/'))
      .where((p) => File(p).existsSync());
  final findings = <String>[];
  for (final path in files) {
    final lines = File(path).readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trimLeft().startsWith('//')) continue;
      if (_rawColor.hasMatch(line) || _materialColor.hasMatch(line)) {
        findings.add('$path:${i + 1}  ${line.trim()}');
      }
    }
  }
  if (findings.isNotEmpty) {
    stderr.writeln(
      'Design-token guard: use VesperColors / theme extensions instead of raw '
      'colors outside app/lib/theme/ (design-system.md):\n  ${findings.join('\n  ')}',
    );
    exit(1);
  }
}
