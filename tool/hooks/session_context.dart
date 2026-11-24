// SessionStart: inject branch state, deadline countdown and the next open spec task.
import 'dart:io';

Future<String> _git(List<String> args) async {
  final r = await Process.run('git', args);
  return (r.stdout as String).trim();
}

Future<void> main() async {
  final branch = await _git(['rev-parse', '--abbrev-ref', 'HEAD']);
  final dirty = (await _git(['status', '--porcelain'])).split('\n').where((l) => l.isNotEmpty);
  final ahead = await _git(['rev-list', '--count', '@{u}..HEAD']);
  final last = await _git(['log', '-1', '--format=%h %s (%cr)']);

  final deadline = DateTime.utc(2026, 12, 4, 22); // Dec 4, 2:00 PM PT (PST = UTC-8)
  final credits = DateTime.utc(2026, 12, 1, 20); // Dec 1, 12:00 PM PT
  final now = DateTime.now().toUtc();
  String left(DateTime t) {
    final d = t.difference(now);
    if (d.isNegative) return 'PASSED';
    return '${d.inDays}d ${d.inHours % 24}h';
  }

  String? nextTask;
  final specs = Directory('.kiro/specs');
  if (specs.existsSync()) {
    final dirs = specs.listSync().whereType<Directory>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    outer:
    for (final dir in dirs) {
      final tasks = File('${dir.path}/tasks.md');
      if (!tasks.existsSync()) continue;
      for (final line in tasks.readAsLinesSync()) {
        final m = RegExp(r'^\s*- \[ \]\s+(.*)$').firstMatch(line);
        if (m != null) {
          nextTask = '${dir.uri.pathSegments.where((s) => s.isNotEmpty).last}: ${m.group(1)}';
          break outer;
        }
      }
    }
  }

  stdout.writeln('''
[Vesper session context]
Branch: $branch (${ahead.isEmpty ? '?' : ahead} commit(s) not pushed) | Uncommitted files: ${dirty.length}
Last commit: $last
Submission deadline in ${left(deadline)} | Kiro credits request deadline in ${left(credits)}
Next open task: ${nextTask ?? 'none found'}
Reminder: commit + `git push origin develop` after every milestone; never push to main.''');
}
