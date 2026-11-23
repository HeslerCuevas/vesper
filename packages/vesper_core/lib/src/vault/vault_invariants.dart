import '../model/action_item.dart';
import '../model/common.dart';
import '../model/memory_card.dart';
import '../model/memory_thread.dart';
import 'vault_snapshot.dart';

/// One broken rule in a vault, with a stable [code] tools and tests can match on.
class VaultViolation {
  const VaultViolation(this.code, this.path, this.message);

  /// Machine-readable rule name, for example `missing_card` or `thread_self_link`.
  final String code;

  /// Where it is, for example `cards[3].rawInputs[0].mediaId`.
  final String path;
  final String message;

  Map<String, Object?> toJson() => {'code': code, 'path': path, 'message': message};

  @override
  String toString() => '$code at $path: $message';
}

/// The rules a vault must satisfy beyond what JSON Schema can say: references that must
/// resolve, relations that must be symmetric and unique, ranges that compare two fields.
///
/// Pure Dart, shared by the seed tests and the vesper-vault MCP server's
/// `validate_vault` tool.
abstract final class VaultInvariants {
  /// Every violation in [vault], in document order. An empty list means the vault is sound.
  static List<VaultViolation> check(VaultSnapshot vault) {
    final out = <VaultViolation>[];
    void add(String code, String path, String message) =>
        out.add(VaultViolation(code, path, message));

    // ------------------------------------------------------------ unique ids
    void unique(String label, Iterable<String> ids) {
      final seen = <String>{};
      var i = 0;
      for (final id in ids) {
        if (!seen.add(id)) add('duplicate_id', '$label[$i]', 'Id "$id" is used more than once');
        i++;
      }
    }

    unique('cards', vault.cards.map((c) => c.id));
    unique('threads', vault.threads.map((t) => t.id));
    unique('actionItems', vault.actionItems.map((a) => a.id));
    unique('dossiers', vault.dossiers.map((d) => d.id));
    unique('notifications', vault.notifications.map((n) => n.id));
    unique('media', vault.media.map((m) => m.id));

    final cards = {for (final c in vault.cards) c.id: c};
    final media = {for (final m in vault.media) m.id: m};

    // ------------------------------------------------------------ cards
    for (final (i, card) in vault.cards.indexed) {
      final at = 'cards[$i] (${card.id})';
      if (card.lastInteractedAt.isBefore(card.createdAt)) {
        add('interaction_before_creation', at, 'lastInteractedAt is before createdAt');
      }
      final expiry = card.expiresAt;
      if (expiry != null && expiry.isBefore(card.createdAt)) {
        add('expiry_before_creation', at, 'expiresAt is before createdAt');
      }

      for (final (j, raw) in card.rawInputs.indexed) {
        final mediaId = raw.mediaId;
        if (mediaId != null && !media.containsKey(mediaId)) {
          add('missing_media', '$at.rawInputs[$j].mediaId', 'No media entry "$mediaId"');
        }
      }

      _checkTranscript(card, at, add);
      _checkTable(card, at, add);
      _checkEmbedding(card, at, add);
      _checkPalette(card, at, add);
      _checkBrainDump(card, at, cards, media, add);
    }

    // ------------------------------------------------------------ threads
    final pairs = <String>{};
    for (final (i, t) in vault.threads.indexed) {
      final at = 'threads[$i] (${t.id})';
      if (t.sourceCardId == t.targetCardId) {
        add('thread_self_link', at, 'A card cannot be linked to itself');
      }
      for (final end in [t.sourceCardId, t.targetCardId]) {
        if (!cards.containsKey(end)) add('missing_card', at, 'No card "$end"');
      }
      final pair = ([t.sourceCardId, t.targetCardId]..sort()).join('|');
      if (!pairs.add('${t.relationshipType.name}:$pair')) {
        add(
          'thread_duplicate',
          at,
          'The same pair already has a ${t.relationshipType.name} thread',
        );
      }
      if (t.confidenceScore < 0 || t.confidenceScore > 1) {
        add('thread_confidence', at, 'confidenceScore ${t.confidenceScore} is outside [0, 1]');
      }
      if (t.relationshipType == RelationshipType.contradiction) {
        _checkQuotes(t, at, cards, add);
      }
    }

    // ------------------------------------------------------------ actions
    for (final (i, a) in vault.actionItems.indexed) {
      final at = 'actionItems[$i] (${a.id})';
      if (!cards.containsKey(a.sourceCardId)) {
        add('missing_card', at, 'No card "${a.sourceCardId}"');
      }
      if (a.isGoal) {
        if (a.microSteps.length < 3 || a.microSteps.length > 5) {
          add(
            'micro_step_count',
            at,
            'A goal needs 3 to 5 micro-steps, has ${a.microSteps.length}',
          );
        }
      }
      final slots = <DateTime>{};
      for (final (j, s) in a.microSteps.indexed) {
        if (s.estimatedMinutes != 10) {
          add('micro_step_minutes', '$at.microSteps[$j]', 'A micro-step is 10 minutes');
        }
        final slot = s.scheduledSlot;
        if (slot != null && !slots.add(slot)) {
          add('micro_step_overlap', '$at.microSteps[$j]', 'Two steps share the slot $slot');
        }
      }
      if (a.status == ActionStatus.completed && a.completedAt == null) {
        add('completed_without_time', at, 'A completed item needs completedAt');
      }
    }

    // ------------------------------------------------------------ dossiers
    for (final (i, d) in vault.dossiers.indexed) {
      final at = 'dossiers[$i] (${d.id})';
      for (final id in d.mentionedInCardIds) {
        if (!cards.containsKey(id)) add('missing_card', at, 'No card "$id"');
      }
      for (final t in d.aggregatedTraits) {
        if (!cards.containsKey(t.sourceCardId)) {
          add('missing_card', at, 'Trait source "${t.sourceCardId}" does not exist');
        }
      }
      final actions = {for (final a in vault.actionItems) a.id};
      for (final id in d.openActionItemIds) {
        if (!actions.contains(id)) add('missing_action', at, 'No action item "$id"');
      }
    }

    // ------------------------------------------------------------ notifications
    for (final (i, n) in vault.notifications.indexed) {
      final at = 'notifications[$i] (${n.id})';
      for (final id in [n.sourceCardId, ...?n.relatedCardIds]) {
        if (!cards.containsKey(id)) add('missing_card', at, 'No card "$id"');
      }
    }
    return out;
  }

  static String _cardText(MemoryCard c) => [
    for (final r in c.rawInputs) r.text,
    for (final s in c.transcriptSegments ?? const <TranscriptSegment>[]) s.text,
  ].whereType<String>().join(' ');

  static void _checkQuotes(
    MemoryThread t,
    String at,
    Map<String, MemoryCard> cards,
    void Function(String, String, String) add,
  ) {
    final quotes = t.quotes;
    if (quotes == null) {
      add('contradiction_quotes', at, 'A contradiction must quote both spans');
      return;
    }
    final source = cards[t.sourceCardId];
    final target = cards[t.targetCardId];
    if (source != null && !_cardText(source).contains(quotes.sourceSpan)) {
      add('contradiction_quotes', at, 'sourceSpan is not in the source card text');
    }
    if (target != null && !_cardText(target).contains(quotes.targetSpan)) {
      add('contradiction_quotes', at, 'targetSpan is not in the target card text');
    }
  }

  static void _checkTranscript(
    MemoryCard card,
    String at,
    void Function(String, String, String) add,
  ) {
    final segments = card.transcriptSegments;
    if (segments == null) return;
    var previousEnd = 0.0;
    for (final (i, s) in segments.indexed) {
      if (s.startSec < 0 || s.startSec >= s.endSec) {
        add('transcript_range', '$at.transcriptSegments[$i]', 'Needs 0 <= startSec < endSec');
      }
      if (s.startSec < previousEnd) {
        add('transcript_order', '$at.transcriptSegments[$i]', 'Segments overlap or are unsorted');
      }
      previousEnd = s.endSec;
    }
  }

  static void _checkTable(MemoryCard card, String at, void Function(String, String, String) add) {
    final table = card.structuredTable;
    if (table == null) return;
    for (final (i, row) in table.rows.indexed) {
      if (row.length != table.headers.length) {
        add(
          'table_shape',
          '$at.structuredTable.rows[$i]',
          'Row has ${row.length} cells, headers ${table.headers.length}',
        );
      }
    }
  }

  static void _checkEmbedding(
    MemoryCard card,
    String at,
    void Function(String, String, String) add,
  ) {
    final e = card.embedding;
    if (e != null && e.vector.length != e.dims) {
      add('embedding_dims', '$at.embedding', 'dims ${e.dims} but ${e.vector.length} components');
    }
  }

  static void _checkPalette(MemoryCard card, String at, void Function(String, String, String) add) {
    final v = card.visualMetadata;
    final shares = v?.paletteShares;
    if (v == null || shares == null) return;
    if (shares.length != v.hexPalette.length) {
      add('palette_shape', '$at.visualMetadata', 'paletteShares and hexPalette differ in length');
    }
    final total = shares.fold<double>(0, (a, b) => a + b);
    if (total > 1.0 + 1e-6) {
      add('palette_shares', '$at.visualMetadata', 'paletteShares sum to $total, more than 1');
    }
  }

  static void _checkBrainDump(
    MemoryCard card,
    String at,
    Map<String, MemoryCard> cards,
    Map<String, MediaEntry> media,
    void Function(String, String, String) add,
  ) {
    final parentId = card.brainDumpParentId;
    final slice = card.audioSlice;
    if (parentId == null && slice == null) return;
    if (parentId == null || slice == null) {
      add('brain_dump_link', at, 'brainDumpParentId and audioSlice go together');
      return;
    }
    final parent = cards[parentId];
    if (parent == null) {
      add('missing_card', at, 'No Brain Dump parent "$parentId"');
      return;
    }
    final mediaId = parent.rawInputs.where((r) => r.mediaId != null).firstOrNull?.mediaId;
    final duration = mediaId == null ? null : media[mediaId]?.durationSec;
    if (slice.startSec < 0 || slice.startSec >= slice.endSec) {
      add('brain_dump_slice', at, 'Needs 0 <= startSec < endSec');
    } else if (duration != null && slice.endSec > duration + 1e-6) {
      add(
        'brain_dump_slice',
        at,
        'The slice ends at ${slice.endSec}s, past the ${duration}s recording',
      );
    }
  }
}
