import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:clock/clock.dart';
import 'package:vesper_core/vesper_core.dart';

import '../cards/card_repository.dart';
import '../db/vesper_database.dart';
import '../dossiers/dossier_service.dart';
import '../media/media_store.dart';
import '../notifications/notification_repository.dart';

/// A vault export: one zip, and what is in it.
class VaultExport {
  const VaultExport({
    required this.fileName,
    required this.bytes,
    required this.cards,
    required this.media,
  });

  final String fileName;
  final Uint8List bytes;
  final int cards;
  final int media;
}

/// Exports the whole vault for the Seance Crew (spec 06, task 3.2, Requirement 5.1).
///
/// The archive holds `vault.json`, a `VaultSnapshot` that validates against
/// `contracts/vault_snapshot.schema.json`, and every original under `media/`, byte for byte
/// (GR-04), named in the snapshot's `media` list. Unzip it and point the `vesper-vault` MCP
/// server at `vault.json`; the crew answers with a `.vesper-insights.json`.
class VaultExporter {
  VaultExporter({
    required VesperDatabase database,
    required this._cards,
    required this._media,
    required this._dossiers,
    required this._notifications,
    required this._loadItems,
  }) : _db = database;

  final VesperDatabase _db;
  final CardRepository _cards;
  final MediaStore _media;
  final DossierService _dossiers;
  final NotificationRepository _notifications;
  final Future<List<ActionItem>> Function() _loadItems;

  /// The path of the snapshot inside the archive.
  static const snapshotPath = 'vault.json';

  /// The archive path of media [id].
  static String mediaPath(String id, String mime) => 'media/$id.${MediaMime.extensionFor(mime)}';

  /// "Vesper vault 2026-12-01.zip".
  static String fileNameFor(DateTime now) {
    String two(int n) => n.toString().padLeft(2, '0');
    final local = now.toLocal();
    return 'Vesper vault ${local.year}-${two(local.month)}-${two(local.day)}.zip';
  }

  /// The vault as a snapshot. Media entries point at the paths [build] writes.
  Future<VaultSnapshot> snapshot({DateTime? now}) async {
    final cards = await _cards.watchAll().first;
    final rows = await _db.select(_db.media).get();
    return VaultSnapshot(
      generatedAt: (now ?? clock.now()).toUtc(),
      cards: cards,
      threads: [for (final r in await _db.select(_db.threads).get()) _threadOf(r)],
      actionItems: await _loadItems(),
      dossiers: await _dossiers.load(),
      notifications: await _notifications.all(),
      media: [
        for (final r in rows)
          MediaEntry(
            id: r.id,
            mime: r.mime,
            path: mediaPath(r.id, r.mime),
            sha256: r.sha256,
            width: r.width,
            height: r.height,
            durationSec: r.durationSec,
          ),
      ],
    );
  }

  /// The zip: `vault.json`, `README.txt` and `media/*`.
  Future<VaultExport> build({DateTime? now}) async {
    final at = (now ?? clock.now()).toUtc();
    final snapshot = await this.snapshot(now: at);
    final archive = Archive()
      ..add(
        ArchiveFile.string(
          snapshotPath,
          const JsonEncoder.withIndent('  ').convert(snapshot.toJson()),
        ),
      )
      ..add(ArchiveFile.string('README.txt', _readme));
    for (final entry in snapshot.media) {
      final file = ArchiveFile.bytes(entry.path, await _media.read(entry.id));
      // Pictures and recordings are already compressed: store them as they are.
      file.compression = CompressionType.none;
      archive.add(file);
    }
    return VaultExport(
      fileName: fileNameFor(at),
      bytes: ZipEncoder().encodeBytes(archive),
      cards: snapshot.cards.length,
      media: snapshot.media.length,
    );
  }

  static MemoryThread _threadOf(ThreadRow r) => MemoryThread(
    id: r.id,
    sourceCardId: r.sourceCardId,
    targetCardId: r.sourceCardId == r.aId ? r.bId : r.aId,
    relationshipType: switch (r.type) {
      'contradiction' => RelationshipType.contradiction,
      'serendipity' => RelationshipType.serendipity,
      _ => RelationshipType.semanticLink,
    },
    explanation: r.explanation,
    confidenceScore: r.confidence,
    createdAt: r.createdAt,
    quotes: r.quotes == null ? null : ThreadQuotes.fromJson(Map<String, dynamic>.from(r.quotes!)),
    resolution: r.resolution == null
        ? null
        : ThreadResolution.fromJson(Map<String, dynamic>.from(r.resolution!)),
  );

  static const _readme =
      'Vesper vault export\n'
      '\n'
      'vault.json   the whole vault as a VaultSnapshot (contracts/vault_snapshot.schema.json)\n'
      'media/       every original, byte for byte, as named in the "media" list\n'
      '\n'
      'Give vault.json to the vesper-vault MCP server of the vesper-crew Kiro Crew app. The\n'
      'Seance Crew answers with a .vesper-insights.json file: in Vesper open Settings and press\n'
      '"Import insights". Importing only adds threads, contradictions, dossier traits, serendipity\n'
      'pairs and Memory Echo digests. It never changes or deletes anything you saved.\n';
}
