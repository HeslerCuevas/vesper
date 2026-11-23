// PostFileSave on *.dart: format-check and analyze the saved file inside its package.
import 'dart:io';

import '_hook_io.dart';

Future<void> main() async {
  final files = (await changedPaths(await readEvent()))
      .where((p) => p.endsWith('.dart') && File(p).existsSync())
      .toList();
  if (files.isEmpty) exit(0);

  final problems = StringBuffer();
  for (final file in files) {
    final root = packageRootOf(file);
    if (root == null) continue; // not inside a Dart package yet
    final abs = File(file).absolute.path;

    final fmt = await Process.run('dart', [
      'format',
      '--output=none',
      '--set-exit-if-changed',
      '--line-length=100',
      abs,
    ], runInShell: true);
    if (fmt.exitCode != 0) {
      problems.writeln('dart format: $file is not formatted (run `dart format -l 100 $file`).');
    }

    final analyze = await Process.run(
      'dart',
      ['analyze', '--fatal-infos', abs],
      workingDirectory: root,
      runInShell: true,
    );
    if (analyze.exitCode != 0) {
      problems
        ..writeln('dart analyze found issues in $file:')
        ..writeln((analyze.stdout as String).trim());
    }
  }

  if (problems.isNotEmpty) fail(problems.toString().trim());
  stdout.writeln('analyze-on-save: ${files.length} file(s) clean.');
}
