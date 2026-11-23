import 'dart:io';

import 'package:args/args.dart';
import 'package:vesper_core/vesper_core.dart';

/// Entry point for the vesper-vault MCP server.
///
/// The stdio MCP transport and the six read-only tools land in spec 01 task 10.
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('vault', help: 'Path to a VaultSnapshot JSON file.')
    ..addFlag('help', abbr: 'h', negatable: false);
  final args = parser.parse(arguments);
  if (args.flag('help')) {
    stdout.writeln('vesper_vault_mcp (vesper_core $vesperCoreVersion)\n${parser.usage}');
    return;
  }
  stderr.writeln('vesper_vault_mcp: server not implemented yet (spec 01 task 10).');
  exitCode = 64;
}
