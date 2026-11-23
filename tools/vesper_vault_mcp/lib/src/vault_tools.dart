import 'package:vesper_core/vesper_core.dart';

/// Thrown for a bad tool argument. The server turns it into an error result.
class ToolArgumentError implements Exception {
  const ToolArgumentError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The six read-only tools, as plain functions over a [VaultSnapshot].
///
/// Everything numeric comes from `vesper_core` (`Decay`, `ExpiryPolicy`,
/// `VaultInvariants`); nothing here writes, so the server cannot change a vault.
abstract final class VaultTools {
  static const int defaultLimit = 50;
  static const int maxLimit = 500;

  // ------------------------------------------------------------------ helpers

  static double _days(Duration d) =>
      double.parse((d.inMicroseconds / Duration.microsecondsPerDay).toStringAsFixed(3));

  static double _round(double v) => double.parse(v.toStringAsFixed(4));

  /// Parses an ISO 8601 date or date-time ("2026-12-01" or "2026-12-01T09:00:00Z").
  /// A value without a zone is read as UTC, so results do not depend on the machine.
  static DateTime parseInstant(Object? value, String name) {
    if (value is! String || value.trim().isEmpty) {
      throw ToolArgumentError('"$name" is required: an ISO 8601 date or date-time.');
    }
    final parsed = DateTime.tryParse(value.trim());
    if (parsed == null) {
      throw ToolArgumentError('"$name" is not an ISO 8601 date: "$value".');
    }
    return parsed.isUtc
        ? parsed
        : DateTime.utc(
            parsed.year,
            parsed.month,
            parsed.day,
            parsed.hour,
            parsed.minute,
            parsed.second,
            parsed.millisecond,
          );
  }

  static int _limit(Object? value) {
    if (value == null) return defaultLimit;
    if (value is! num || value < 1) throw const ToolArgumentError('"limit" must be 1 or more.');
    return value.toInt().clamp(1, maxLimit);
  }

  static Map<String, Object?> _summary(MemoryCard c, {required DateTime asOf}) => {
    'id': c.id,
    'headline': c.headline,
    'createdAt': c.createdAt.toIso8601String(),
    'ageDays': _days(asOf.difference(c.createdAt)),
    'modalities': [for (final m in c.modalities) m.name],
    'pinned': c.isPinned,
    'expiresAt': c.expiresAt?.toIso8601String(),
    'brainDumpParentId': c.brainDumpParentId,
    'tags': c.topicTags,
  };

  // ------------------------------------------------------------------ vault_stats

  static Map<String, Object?> vaultStats(VaultSnapshot v) {
    final byModality = <String, int>{};
    for (final c in v.cards) {
      for (final m in c.modalities) {
        byModality[m.name] = (byModality[m.name] ?? 0) + 1;
      }
    }
    final threadsByType = <String, int>{};
    for (final t in v.threads) {
      threadsByType[t.relationshipType.name] = (threadsByType[t.relationshipType.name] ?? 0) + 1;
    }
    final actionsByStatus = <String, int>{};
    for (final a in v.actionItems) {
      actionsByStatus[a.status.name] = (actionsByStatus[a.status.name] ?? 0) + 1;
    }
    final created = v.cards.map((c) => c.createdAt).toList()..sort();
    final audioSeconds = v.media.fold<double>(0, (s, m) => s + (m.durationSec ?? 0));
    return {
      'generatedAt': v.generatedAt.toIso8601String(),
      'seedVersion': v.seedVersion,
      'cards': v.cards.length,
      'cardsByModality': byModality,
      'pinned': v.cards.where((c) => c.isPinned).length,
      'permanent': v.cards.where(ExpiryPolicy.isPermanent).length,
      'withExpiry': v.cards.where((c) => !ExpiryPolicy.isPermanent(c)).length,
      'brainDumpChildren': v.cards.where((c) => c.brainDumpParentId != null).length,
      'withTranscript': v.cards.where((c) => c.transcriptSegments?.isNotEmpty ?? false).length,
      'withTable': v.cards.where((c) => c.structuredTable != null).length,
      'withEmbedding': v.cards.where((c) => c.embedding != null).length,
      'oldestCard': created.isEmpty ? null : created.first.toIso8601String(),
      'newestCard': created.isEmpty ? null : created.last.toIso8601String(),
      'threads': v.threads.length,
      'threadsByType': threadsByType,
      'actionItems': v.actionItems.length,
      'actionItemsByStatus': actionsByStatus,
      'goals': v.actionItems.where((a) => a.isGoal).length,
      'dossiers': v.dossiers.length,
      'notifications': v.notifications.length,
      'media': v.media.length,
      'audioSeconds': double.parse(audioSeconds.toStringAsFixed(1)),
    };
  }

  // ------------------------------------------------------------------ list_cards

  static Map<String, Object?> listCards(
    VaultSnapshot v, {
    String? modality,
    num? minAgeDays,
    num? maxAgeDays,
    bool? pinned,
    DateTime? asOf,
    Object? limit,
  }) {
    Modality? wanted;
    if (modality != null) {
      wanted = Modality.values.where((m) => m.name == modality).firstOrNull;
      if (wanted == null) {
        throw ToolArgumentError(
          '"modality" must be one of ${Modality.values.map((m) => m.name).join(', ')}.',
        );
      }
    }
    final at = asOf ?? v.generatedAt;
    final matches = <MemoryCard>[];
    for (final c in v.cards) {
      final age = _days(at.difference(c.createdAt));
      if (wanted != null && !c.modalities.contains(wanted)) continue;
      if (minAgeDays != null && age < minAgeDays) continue;
      if (maxAgeDays != null && age > maxAgeDays) continue;
      if (pinned != null && c.isPinned != pinned) continue;
      matches.add(c);
    }
    matches.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final max = _limit(limit);
    return {
      'asOf': at.toIso8601String(),
      'total': matches.length,
      'returned': matches.length < max ? matches.length : max,
      'cards': [for (final c in matches.take(max)) _summary(c, asOf: at)],
    };
  }

  // ------------------------------------------------------------------ get_card

  static Map<String, Object?> getCard(
    VaultSnapshot v,
    String? id, {
    bool includeEmbedding = false,
  }) {
    if (id == null || id.isEmpty) throw const ToolArgumentError('"id" is required.');
    final card = v.cards.where((c) => c.id == id).firstOrNull;
    if (card == null) throw ToolArgumentError('No card with id "$id".');
    final json = Map<String, Object?>.of(card.toJson());
    if (!includeEmbedding) {
      final e = card.embedding;
      json['embedding'] = e == null ? null : {'model': e.model, 'dims': e.dims, 'omitted': true};
    }
    return {
      'card': json,
      'threads': [
        for (final t in v.threads)
          if (t.sourceCardId == id || t.targetCardId == id) t.toJson(),
      ],
      'actionItems': [
        for (final a in v.actionItems)
          if (a.sourceCardId == id) a.toJson(),
      ],
      'dossiers': [
        for (final d in v.dossiers)
          if (d.mentionedInCardIds.contains(id)) {'id': d.id, 'name': d.name},
      ],
      'children': [
        for (final c in v.cards)
          if (c.brainDumpParentId == id) c.id,
      ],
    };
  }

  // ------------------------------------------------------------------ validate_vault

  /// [schemaErrors] come from the JSON Schema pass (empty when it passed or was skipped),
  /// [schemaChecked] says whether that pass ran. [vault] is `null` when the document did
  /// not even parse into the models.
  static Map<String, Object?> validateVault({
    required VaultSnapshot? vault,
    required List<Map<String, Object?>> schemaErrors,
    required bool schemaChecked,
    String? parseError,
  }) {
    final invariants = vault == null ? const <VaultViolation>[] : VaultInvariants.check(vault);
    final ok = schemaErrors.isEmpty && parseError == null && invariants.isEmpty;
    return {
      'valid': ok,
      'schema': {'checked': schemaChecked, 'errors': schemaErrors},
      'parseError': parseError,
      'invariants': {
        'checked': vault != null,
        'violations': [for (final x in invariants) x.toJson()],
      },
    };
  }

  // ------------------------------------------------------------------ preview_decay

  static Map<String, Object?> previewDecay(VaultSnapshot v, DateTime at, {Object? limit}) {
    final rows = [
      for (final c in v.cards)
        () {
          final p = Decay.ofCard(c, now: at);
          return (card: c, prominence: p);
        }(),
    ]..sort((a, b) => a.prominence.compareTo(b.prominence));
    int count(bool Function(double p) test) => rows.where((r) => test(r.prominence)).length;
    final max = _limit(limit);
    return {
      'at': at.toIso8601String(),
      'note': 'Decay is visual only. Nothing is ever deleted because of it (GR-03).',
      'cards': v.cards.length,
      'crisp': count((p) => p >= 1.0),
      'fading': count((p) => p < 1.0 && p > Decay.floorProminence),
      'atFloor': count((p) => p <= Decay.floorProminence),
      'mostMisted': [
        for (final r in rows.take(max))
          {
            'id': r.card.id,
            'headline': r.card.headline,
            'pinned': r.card.isPinned,
            'lastInteractedAt': r.card.lastInteractedAt.toIso8601String(),
            'ageDays': _days(at.difference(r.card.lastInteractedAt)),
            'prominence': _round(r.prominence),
            'mistIntensity': _round(Decay.mistIntensity(r.prominence)),
            'veilAlpha': _round(Decay.veilAlpha(r.prominence)),
            'primaryTextAlpha': _round(Decay.textAlphaFor(TextRole.primary, r.prominence)),
            'secondaryTextAlpha': _round(Decay.textAlphaFor(TextRole.secondary, r.prominence)),
          },
      ],
    };
  }

  // ------------------------------------------------------------------ preview_expiry

  static Map<String, Object?> previewExpiry(VaultSnapshot v, DateTime at) {
    final due = <Map<String, Object?>>[];
    final pending = <Map<String, Object?>>[];
    for (final c in v.cards) {
      if (ExpiryPolicy.isPermanent(c)) continue;
      final row = {
        'id': c.id,
        'headline': c.headline,
        'expiresAt': c.expiresAt!.toIso8601String(),
        'remainingMinutes': ExpiryPolicy.remaining(c, now: at)!.inMinutes,
      };
      (ExpiryPolicy.dueForDissolve(c, now: at) ? due : pending).add(row);
    }
    return {
      'at': at.toIso8601String(),
      'note':
          'A preview only. Only a card with an explicit expiresAt can ever dissolve (GR-03), '
          'and this server never deletes anything.',
      'permanent': v.cards.where(ExpiryPolicy.isPermanent).length,
      'wouldDissolve': due,
      'stillPending': pending,
    };
  }
}
