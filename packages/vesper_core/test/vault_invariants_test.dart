import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  final vault = VaultSnapshot.fromJson(
    jsonDecode(File('../../app/assets/seed/guest_vault.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  Set<String> codes(VaultSnapshot v) => {for (final x in VaultInvariants.check(v)) x.code};

  test('the Guest Vault satisfies every invariant', () {
    expect(VaultInvariants.check(vault), isEmpty);
  });

  test('an empty vault is sound', () {
    expect(VaultInvariants.check(VaultSnapshot(generatedAt: DateTime.utc(2026))), isEmpty);
  });

  group('each rule fires', () {
    test('duplicate ids', () {
      final v = vault.copyWith(cards: [...vault.cards, vault.cards.first]);
      expect(codes(v), contains('duplicate_id'));
    });

    test('a raw input pointing at missing media', () {
      final card = vault.cards.firstWhere((c) => c.rawInputs.any((r) => r.mediaId != null));
      final broken = card.copyWith(
        rawInputs: [
          for (final r in card.rawInputs) r.copyWith(mediaId: r.mediaId == null ? null : 'gone'),
        ],
      );
      final v = vault.copyWith(cards: [for (final c in vault.cards) c.id == card.id ? broken : c]);
      expect(codes(v), contains('missing_media'));
    });

    test('a self link, a duplicate pair and a thread to nowhere', () {
      final t = vault.threads.first;
      final v = vault.copyWith(
        threads: [
          ...vault.threads,
          t.copyWith(id: 'self', targetCardId: t.sourceCardId),
          t.copyWith(id: 'dup', sourceCardId: t.targetCardId, targetCardId: t.sourceCardId),
          t.copyWith(
            id: 'ghost',
            targetCardId: 'nobody',
            relationshipType: RelationshipType.serendipity,
          ),
        ],
      );
      expect(codes(v), containsAll(['thread_self_link', 'thread_duplicate', 'missing_card']));
    });

    test('a contradiction that quotes text the cards do not contain', () {
      final t = vault.threads.firstWhere(
        (t) => t.relationshipType == RelationshipType.contradiction,
      );
      final broken = t.copyWith(
        quotes: const ThreadQuotes(sourceSpan: 'invented', targetSpan: 'also invented'),
      );
      final v = vault.copyWith(threads: [for (final x in vault.threads) x.id == t.id ? broken : x]);
      expect(codes(v), contains('contradiction_quotes'));
    });

    test('a goal with too few micro-steps', () {
      final goal = vault.actionItems.firstWhere((a) => a.isGoal);
      final broken = goal.copyWith(microSteps: goal.microSteps.take(1).toList());
      final v = vault.copyWith(
        actionItems: [for (final a in vault.actionItems) a.id == goal.id ? broken : a],
      );
      expect(codes(v), contains('micro_step_count'));
    });

    test('a Brain Dump slice past the end of the recording', () {
      final child = vault.cards.firstWhere((c) => c.audioSlice != null);
      final broken = child.copyWith(audioSlice: const AudioSlice(startSec: 30, endSec: 999));
      final v = vault.copyWith(cards: [for (final c in vault.cards) c.id == child.id ? broken : c]);
      expect(codes(v), contains('brain_dump_slice'));
    });

    test('a table row of the wrong width', () {
      final card = vault.cards.firstWhere((c) => c.structuredTable != null);
      final t = card.structuredTable!;
      final broken = card.copyWith(
        structuredTable: StructuredTable(
          headers: t.headers,
          rows: [
            ...t.rows,
            ['only one'],
          ],
        ),
      );
      final v = vault.copyWith(cards: [for (final c in vault.cards) c.id == card.id ? broken : c]);
      expect(codes(v), contains('table_shape'));
    });

    test('a transcript out of order and an embedding of the wrong size', () {
      final card = vault.cards.firstWhere((c) => (c.transcriptSegments?.length ?? 0) > 1);
      final segments = card.transcriptSegments!.reversed.toList();
      final broken = card.copyWith(
        transcriptSegments: segments,
        // Claim a size the vector does not have, whatever size the seed's embeddings are.
        embedding: card.embedding!.copyWith(dims: card.embedding!.dims == 256 ? 512 : 256),
      );
      final v = vault.copyWith(cards: [for (final c in vault.cards) c.id == card.id ? broken : c]);
      expect(codes(v), containsAll(['transcript_order', 'embedding_dims']));
    });

    test('timestamps that run backwards', () {
      final card = vault.cards.first;
      final broken = card.copyWith(
        lastInteractedAt: card.createdAt.subtract(const Duration(days: 1)),
        expiresAt: card.createdAt.subtract(const Duration(days: 1)),
      );
      final v = vault.copyWith(cards: [for (final c in vault.cards) c.id == card.id ? broken : c]);
      expect(codes(v), containsAll(['interaction_before_creation', 'expiry_before_creation']));
    });

    test('a dossier, notification or action pointing at a missing card', () {
      final v = vault.copyWith(
        dossiers: [
          vault.dossiers.first.copyWith(mentionedInCardIds: ['nobody']),
        ],
        notifications: [vault.notifications.first.copyWith(sourceCardId: 'nobody')],
        actionItems: [vault.actionItems.first.copyWith(sourceCardId: 'nobody')],
      );
      final found = VaultInvariants.check(v).where((x) => x.code == 'missing_card');
      expect(found.length, greaterThanOrEqualTo(3));
    });
  });

  test('violations name the rule, the place and the problem', () {
    final v = vault.copyWith(cards: [...vault.cards, vault.cards.first]);
    final x = VaultInvariants.check(v).first;
    expect(x.toJson().keys, containsAll(['code', 'path', 'message']));
    expect(x.toString(), contains(x.code));
  });
}
