import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dart_mcp/server.dart';
import 'package:vesper_core/vesper_core.dart';

import 'contracts.dart';
import 'vault_tools.dart';

/// A vault file on disk, read fresh on every call so edits show up without a restart.
/// The server only ever reads it.
class VaultSource {
  VaultSource(this.file, {this.contracts});

  final File file;

  /// The contract schemas for `validate_vault`; `null` skips the schema pass.
  final ContractSchemas? contracts;

  /// Reads and parses the file. A missing file throws; a file that is not a valid vault
  /// comes back with [LoadedVault.parseError] set instead of throwing, so
  /// `validate_vault` can describe the problem.
  LoadedVault load() {
    if (!file.existsSync()) throw FileSystemException('Vault file not found', file.path);
    final Object? raw;
    try {
      raw = jsonDecode(file.readAsStringSync());
    } on FormatException catch (e) {
      return LoadedVault(null, null, 'The file is not valid JSON: ${e.message}');
    }
    if (raw is! Map<String, dynamic>) {
      return LoadedVault(raw, null, 'The file is not a JSON object.');
    }
    try {
      return LoadedVault(raw, VaultSnapshot.fromJson(raw), null);
    } on Object catch (e) {
      return LoadedVault(raw, null, 'The JSON does not match the vault models: $e');
    }
  }
}

class LoadedVault {
  const LoadedVault(this.raw, this.vault, this.parseError);

  final Object? raw;
  final VaultSnapshot? vault;
  final String? parseError;
}

/// The vesper-vault MCP server: six read-only tools over one vault file.
///
/// Every tool is annotated read-only and idempotent, none opens the file for writing, and
/// all calculations come from `vesper_core`.
base class VesperVaultServer extends MCPServer with ToolsSupport {
  VesperVaultServer(super.channel, {required this.source})
    : super.fromStreamChannel(
        implementation: Implementation(name: 'vesper-vault', version: vesperCoreVersion),
        instructions:
            'Read-only access to a Vesper vault. Use vault_stats for an overview, list_cards '
            'and get_card to look at memories, validate_vault to check the schema and the '
            'invariants, and preview_decay / preview_expiry to see what a date would do.',
      ) {
    registerTool(_statsTool, (r) => _run(() => VaultTools.vaultStats(_vault())));
    registerTool(_listTool, (r) => _run(() => _list(r.arguments ?? const {})));
    registerTool(_getTool, (r) => _run(() => _get(r.arguments ?? const {})));
    registerTool(_validateTool, (r) => _run(_validate));
    registerTool(_decayTool, (r) => _run(() => _decay(r.arguments ?? const {})));
    registerTool(_expiryTool, (r) => _run(() => _expiry(r.arguments ?? const {})));
  }

  final VaultSource source;

  static final _readOnly = ToolAnnotations(
    readOnlyHint: true,
    destructiveHint: false,
    idempotentHint: true,
    openWorldHint: false,
  );

  /// Names of every tool this server exposes.
  static const toolNames = [
    'vault_stats',
    'list_cards',
    'get_card',
    'validate_vault',
    'preview_decay',
    'preview_expiry',
  ];

  // ------------------------------------------------------------------ definitions

  static final _statsTool = Tool(
    name: 'vault_stats',
    description:
        'Counts for the whole vault: cards by modality, pinned and expiring cards, Brain '
        'Dump children, threads, action items, dossiers, notifications and media.',
    inputSchema: Schema.object(properties: const {}),
    annotations: _readOnly,
  );

  static final _listTool = Tool(
    name: 'list_cards',
    description:
        'List cards, newest first, filtered by modality, age and pinned state. Ages are '
        'measured at "asOf" (default: when the vault was generated).',
    inputSchema: Schema.object(
      properties: {
        'modality': Schema.string(
          description: 'One of text, audio, image, url, file.',
          enumValues: [for (final m in Modality.values) m.name],
        ),
        'minAgeDays': Schema.num(description: 'Only cards at least this many days old.'),
        'maxAgeDays': Schema.num(description: 'Only cards at most this many days old.'),
        'pinned': Schema.bool(description: 'true for pinned cards only, false for unpinned only.'),
        'asOf': Schema.string(description: 'ISO 8601 date or date-time to measure ages at.'),
        'limit': Schema.int(description: 'Most cards to return (default 50, at most 500).'),
      },
    ),
    annotations: _readOnly,
  );

  static final _getTool = Tool(
    name: 'get_card',
    description:
        'One card in full, with its threads, action items, dossiers and Brain Dump '
        'children. The embedding vector is left out unless includeEmbedding is true.',
    inputSchema: Schema.object(
      properties: {
        'id': Schema.string(description: 'The card id.'),
        'includeEmbedding': Schema.bool(description: 'Include the embedding vector.'),
      },
      required: ['id'],
    ),
    annotations: _readOnly,
  );

  static final _validateTool = Tool(
    name: 'validate_vault',
    description:
        'Check the vault file against the vault_snapshot JSON Schema and the invariants '
        'JSON Schema cannot express: references resolve, threads are unique and never '
        'self-links, Brain Dump slices fit the recording, tables are rectangular, and more.',
    inputSchema: Schema.object(properties: const {}),
    annotations: _readOnly,
  );

  static final _decayTool = Tool(
    name: 'preview_decay',
    description:
        'How misted each card would look on a date: prominence, mist intensity, veil and '
        'text alpha, most misted first. Visual only; nothing is deleted.',
    inputSchema: Schema.object(
      properties: {
        'at': Schema.string(description: 'ISO 8601 date or date-time to preview.'),
        'limit': Schema.int(description: 'Most cards to list (default 50, at most 500).'),
      },
      required: ['at'],
    ),
    annotations: _readOnly,
  );

  static final _expiryTool = Tool(
    name: 'preview_expiry',
    description:
        'Which cards would dissolve by a date. Only a card with an explicit expiresAt can; '
        'permanent cards never appear. A preview only.',
    inputSchema: Schema.object(
      properties: {'at': Schema.string(description: 'ISO 8601 date or date-time to preview.')},
      required: ['at'],
    ),
    annotations: _readOnly,
  );

  // ------------------------------------------------------------------ handlers

  VaultSnapshot _vault() {
    final loaded = source.load();
    final vault = loaded.vault;
    if (vault == null) {
      throw ToolArgumentError(
        '${loaded.parseError ?? 'The vault could not be read.'} Run validate_vault for details.',
      );
    }
    return vault;
  }

  Map<String, Object?> _list(Map<String, Object?> a) => VaultTools.listCards(
    _vault(),
    modality: a['modality'] as String?,
    minAgeDays: a['minAgeDays'] as num?,
    maxAgeDays: a['maxAgeDays'] as num?,
    pinned: a['pinned'] as bool?,
    asOf: a['asOf'] == null ? null : VaultTools.parseInstant(a['asOf'], 'asOf'),
    limit: a['limit'],
  );

  Map<String, Object?> _get(Map<String, Object?> a) => VaultTools.getCard(
    _vault(),
    a['id'] as String?,
    includeEmbedding: a['includeEmbedding'] == true,
  );

  Map<String, Object?> _validate() {
    final loaded = source.load();
    final schemas = source.contracts;
    return VaultTools.validateVault(
      vault: loaded.vault,
      schemaErrors: schemas == null || loaded.raw == null
          ? const []
          : schemas.validateSnapshot(loaded.raw),
      schemaChecked: schemas != null && loaded.raw != null,
      parseError: loaded.parseError,
    );
  }

  Map<String, Object?> _decay(Map<String, Object?> a) =>
      VaultTools.previewDecay(_vault(), VaultTools.parseInstant(a['at'], 'at'), limit: a['limit']);

  Map<String, Object?> _expiry(Map<String, Object?> a) =>
      VaultTools.previewExpiry(_vault(), VaultTools.parseInstant(a['at'], 'at'));

  // ------------------------------------------------------------------ results

  FutureOr<CallToolResult> _run(Map<String, Object?> Function() body) {
    try {
      final result = body();
      return CallToolResult(
        content: [TextContent(text: const JsonEncoder.withIndent('  ').convert(result))],
        structuredContent: result,
      );
    } on ToolArgumentError catch (e) {
      return CallToolResult(content: [TextContent(text: e.message)], isError: true);
    } on FileSystemException catch (e) {
      return CallToolResult(content: [TextContent(text: '${e.message}: ${e.path}')], isError: true);
    }
  }
}
