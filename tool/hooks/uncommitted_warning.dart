// Stop: nudge when work has sat uncommitted for more than 15 minutes.
import 'dart:io';

Future<void> main() async {
  final r = await Process.run('git', ['status', '--porcelain']);
  final entries = (r.stdout as String)
      .split('\n')
      .where((l) => l.length > 3)
      .map((l) => l.substring(3).trim().replaceAll('"', ''))
      .toList();
  if (entries.isEmpty) exit(0);

  DateTime? oldest;
  for (final p in entries) {
    final path = p.contains(' -> ') ? p.split(' -> ').last : p;
    final type = FileSystemEntity.typeSync(path);
    if (type == FileSystemEntityType.notFound) continue;
    final modified = FileStat.statSync(path).modified;
    if (oldest == null || modified.isBefore(oldest)) oldest = modified;
  }
  if (oldest == null) exit(0);
  final age = DateTime.now().difference(oldest);
  if (age.inMinutes < 15) exit(0);

  stderr.writeln(
    '${entries.length} file(s) have been uncommitted for ${age.inMinutes} min. '
    'If a milestone is done, stage the specific files, commit with a Conventional Commit '
    'message, and run `git push origin develop` (git-workflow.md).',
  );
  exit(1);
}
