// PostFileSave on packages/vesper_core/**: run the property-based test suites.
import 'dart:io';

Future<void> main() async {
  const pkg = 'packages/vesper_core';
  if (!File('$pkg/pubspec.yaml').existsSync()) exit(0);

  final result = await Process.run(
    'dart',
    ['test', '--tags', 'pbt', '--reporter', 'compact'],
    workingDirectory: pkg,
    environment: {'KIRI_RUNS': Platform.environment['KIRI_RUNS'] ?? '100'},
    runInShell: true,
  );
  final out = '${result.stdout}\n${result.stderr}'.trim();
  final tail = out.split('\n').reversed.take(40).toList().reversed.join('\n');
  if (result.exitCode != 0) {
    stderr.writeln(
      'PBT suites FAILED in $pkg. Fix the invariant or keep the shrunk '
      'counterexample as a regression test.\n$tail',
    );
    exit(1);
  }
  stdout.writeln('PBT suites passed.\n$tail');
}
