// Fails when .gitignore would hide any part of .kiro/ (Kiroween HACK-04).
import 'dart:io';

void main() {
  final file = File('.gitignore');
  if (!file.existsSync()) exit(0);
  final offenders = <String>[];
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line.isEmpty || line.startsWith('#') || line.startsWith('!')) continue;
    final pattern = line.replaceAll('\\', '/');
    final hidesKiro =
        pattern.contains('.kiro') ||
        RegExp(r'^/?\.\*/?$').hasMatch(pattern) || // ".*" hides every dotfile
        pattern == '.*/' ||
        pattern == '/.*';
    if (hidesKiro) offenders.add('line ${i + 1}: $line');
  }
  if (offenders.isNotEmpty) {
    stderr.writeln(
      'HACK-04 violation: .gitignore must never exclude .kiro/ or its '
      'subdirectories. Remove:\n  ${offenders.join('\n  ')}',
    );
    exit(1);
  }
  stdout.writeln('gitignore guard: .kiro/ is tracked.');
}
