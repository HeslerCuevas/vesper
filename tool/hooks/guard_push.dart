// PreToolUse on shell tools: block pushes to main/master, force pushes and
// history-destroying commands. Exit code 2 blocks the tool call.
import 'dart:io';

import '_hook_io.dart';

final _blocked = <String, RegExp>{
  'push to a protected branch (main/master)': RegExp(
    r'git\s+push\b[^\n;&|]*\s(origin\s+)?(HEAD:)?(refs/heads/)?(main|master)\b',
  ),
  'force push': RegExp(r'git\s+push\b[^\n;&|]*\s(-f\b|--force\b|--force-with-lease\b)'),
  'hard reset': RegExp(r'git\s+reset\s+--hard\b'),
  'history rewrite': RegExp(r'git\s+(filter-branch|filter-repo)\b'),
  'un-tracking .kiro': RegExp(r'git\s+rm\b[^\n;&|]*\s--cached\b[^\n;&|]*\.kiro'),
};

Future<void> main() async {
  final event = await readEvent();
  final command = _findCommand(event);
  if (command == null) exit(0);
  for (final rule in _blocked.entries) {
    if (rule.value.hasMatch(command)) {
      stderr.writeln(
        'Blocked by Vesper git-workflow guard: ${rule.key}. '
        'Push milestones with `git push origin develop` and merge to main via a PR.',
      );
      exit(2);
    }
  }
}

String? _findCommand(Object? node) {
  if (node is Map) {
    for (final key in const ['command', 'cmd', 'script']) {
      final v = node[key];
      if (v is String) return v;
    }
    for (final v in node.values) {
      final found = _findCommand(v);
      if (found != null) return found;
    }
  } else if (node is List) {
    for (final v in node) {
      final found = _findCommand(v);
      if (found != null) return found;
    }
  }
  return null;
}
