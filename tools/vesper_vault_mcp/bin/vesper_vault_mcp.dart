import 'dart:io';

import 'package:args/args.dart';
import 'package:dart_mcp/stdio.dart';
import 'package:vesper_core/vesper_core.dart';
import 'package:vesper_vault_mcp/vesper_vault_mcp.dart';

/// The vesper-vault MCP server, over stdio.
///
///     dart run bin/vesper_vault_mcp.dart --vault ../../app/assets/seed/guest_vault.json
///
/// stdout carries the protocol, so everything human-readable goes to stderr.
Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('vault', help: 'Path to a VaultSnapshot JSON file (required).')
    ..addOption(
      'contracts',
      help: 'Path to the repository contracts/ folder. Found automatically when omitted.',
    )
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Show this help.');

  final ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (e) {
    stderr.writeln('vesper_vault_mcp: ${e.message}\n${parser.usage}');
    exitCode = 64;
    return;
  }
  if (args.flag('help')) {
    stdout.writeln('vesper_vault_mcp (vesper_core $vesperCoreVersion)\n${parser.usage}');
    return;
  }
  final path = args.option('vault');
  if (path == null) {
    stderr.writeln('vesper_vault_mcp: --vault is required.\n${parser.usage}');
    exitCode = 64;
    return;
  }
  final vault = File(path);
  if (!vault.existsSync()) {
    stderr.writeln('vesper_vault_mcp: vault file not found: $path');
    exitCode = 66;
    return;
  }

  final contractsDir = findContractsDir(
    explicit: args.option('contracts'),
    start: [vault.parent, Directory.current],
  );
  if (contractsDir == null) {
    stderr.writeln(
      'vesper_vault_mcp: contracts/ not found; validate_vault will check invariants only.',
    );
  }

  final server = VesperVaultServer(
    stdioChannel(input: stdin, output: stdout),
    source: VaultSource(
      vault,
      contracts: contractsDir == null ? null : ContractSchemas.load(contractsDir),
    ),
  );
  await server.done;
}
