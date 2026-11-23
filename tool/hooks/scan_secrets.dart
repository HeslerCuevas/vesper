// PostFileSave: flag obvious secrets in the saved file(s) (NFR-06).
import 'dart:io';

import '_hook_io.dart';

final _rules = <String, RegExp>{
  'AWS access key ID': RegExp(r'\b(AKIA|ASIA)[0-9A-Z]{16}\b'),
  'AWS secret access key': RegExp(
    r'aws_?secret_?access_?key\s*[:=]\s*["'
    "'"
    r']?[A-Za-z0-9/+=]{40}',
    caseSensitive: false,
  ),
  'Private key block': RegExp(r'-----BEGIN (RSA |EC |OPENSSH |DSA |)PRIVATE KEY-----'),
  'GitHub token': RegExp(r'\b(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{36}\b'),
  'GitHub fine-grained token': RegExp(r'\bgithub_pat_[A-Za-z0-9_]{60,}\b'),
  'Slack token': RegExp(r'\bxox[abprs]-[A-Za-z0-9-]{10,}\b'),
  'Google API key': RegExp(r'\bAIza[0-9A-Za-z\-_]{35}\b'),
  'Bearer token literal': RegExp(r'Bearer\s+[A-Za-z0-9\-_.=]{30,}'),
};

const _skipExt = {
  '.png',
  '.jpg',
  '.jpeg',
  '.gif',
  '.webp',
  '.ttf',
  '.otf',
  '.wasm',
  '.mp3',
  '.wav',
  '.m4a',
  '.webm',
  '.ico',
  '.jar',
  '.keystore',
  '.zip',
};

Future<void> main() async {
  final files = await changedPaths(await readEvent());
  final findings = <String>[];
  for (final path in files) {
    final f = File(path);
    if (!f.existsSync() || _skipExt.any(path.toLowerCase().endsWith)) continue;
    if (f.lengthSync() > 1024 * 1024) continue;
    final String text;
    try {
      text = f.readAsStringSync();
    } on FileSystemException {
      continue; // binary or unreadable
    }
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      for (final rule in _rules.entries) {
        if (rule.value.hasMatch(lines[i])) findings.add('$path:${i + 1}  ${rule.key}');
      }
    }
  }
  if (findings.isNotEmpty) {
    stderr.writeln(
      'Possible secrets detected. Move them to environment variables or '
      'Lambda config and keep only placeholders in .env.example:\n  '
      '${findings.join('\n  ')}',
    );
    exit(1);
  }
}
