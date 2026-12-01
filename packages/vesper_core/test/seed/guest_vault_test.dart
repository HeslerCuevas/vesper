import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../tool/seed/guest_vault_source.dart';
import '../contract/contract_support.dart';

final _seedDir = Directory('../../app/assets/seed');

VaultSnapshot _load() => VaultSnapshot.fromJson(
  jsonDecode(File('${_seedDir.path}/guest_vault.json').readAsStringSync()) as Map<String, dynamic>,
);

void main() {
  late VaultSnapshot vault;
  late Map<String, dynamic> raw;

  setUpAll(() {
    raw = jsonDecode(
      File('${_seedDir.path}/guest_vault.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    vault = _load();
  });

  group('the committed seed', () {
    test('validates against the vault_snapshot contract', () {
      final result = ContractSchemas.load().validate('vault_snapshot.schema.json', raw);
      expect(result.errors.map((e) => '${e.instancePath}: ${e.message}'), isEmpty);
    });

    test('keeps everything the crew does not write exactly as authored', () {
      // `npm run seed` replaces only derived fields. Authored content, demo state and the
      // generated media must still match the typed Dart definitions.
      final bundle = buildGuestVault();
      final fresh = jsonDecode(jsonEncode(bundle.snapshot.toJson())) as Map<String, dynamic>;
      const eq = DeepCollectionEquality();
      expect(raw['seedVersion'], fresh['seedVersion']);
      expect(raw['generatedAt'], fresh['generatedAt']);
      for (final key in ['threads', 'actionItems', 'dossiers', 'notifications', 'media']) {
        expect(eq.equals(raw[key], fresh[key]), isTrue, reason: key);
      }
      final authored = [
        'id',
        'createdAt',
        'lastInteractedAt',
        'isPinned',
        'rawInputs',
        'modalities',
        'contextStamp',
        'expiresAt',
        'brainDumpParentId',
        'audioSlice',
      ];
      final committed = (raw['cards'] as List).cast<Map<String, dynamic>>();
      final expected = (fresh['cards'] as List).cast<Map<String, dynamic>>();
      expect(committed.map((c) => c['id']), expected.map((c) => c['id']));
      for (var i = 0; i < committed.length; i++) {
        for (final key in authored) {
          expect(
            eq.equals(committed[i][key], expected[i][key]),
            isTrue,
            reason: '${committed[i]['id']}.$key',
          );
        }
      }
      for (final MapEntry(key: path, value: bytes) in bundle.media.entries) {
        expect(File('${_seedDir.path}/$path').readAsBytesSync(), bytes, reason: path);
      }
    });
    test('round-trips through the models', () {
      expect(const DeepCollectionEquality().equals(vault.toJson(), raw), isTrue);
    });

    test('every media file exists and every raw input points at a media entry', () {
      final ids = {for (final m in vault.media) m.id};
      for (final m in vault.media) {
        expect(File('${_seedDir.path}/${m.path}').existsSync(), isTrue, reason: m.path);
      }
      for (final card in vault.cards) {
        for (final r in card.rawInputs) {
          if (r.mediaId != null) expect(ids, contains(r.mediaId), reason: card.id);
        }
      }
    });
  });

  group('Requirement 6.2 content', () {
    test('has at least 24 cards with unique ids', () {
      expect(vault.cards.length, greaterThanOrEqualTo(24));
      expect({for (final c in vault.cards) c.id}.length, vault.cards.length);
    });

    test('spans today, 3 days, 3 weeks and 6 months', () {
      final ages = [for (final c in vault.cards) vault.generatedAt.difference(c.createdAt)];
      bool has(Duration min, Duration max) => ages.any((a) => a >= min && a <= max);
      expect(has(Duration.zero, const Duration(hours: 8)), isTrue, reason: 'today');
      expect(has(const Duration(days: 2), const Duration(days: 4)), isTrue, reason: '3 days');
      expect(has(const Duration(days: 19), const Duration(days: 24)), isTrue, reason: '3 weeks');
      expect(has(const Duration(days: 170), const Duration(days: 200)), isTrue, reason: '6 months');
    });

    test('has voice notes with audio and a transcript', () {
      final voice = vault.cards.where(
        (c) =>
            c.modalities.contains(Modality.audio) &&
            c.brainDumpParentId == null &&
            c.audioSlice == null,
      );
      expect(voice.length, greaterThanOrEqualTo(3));
      for (final c in voice) {
        expect(c.transcriptSegments, isNotEmpty, reason: c.id);
        final media = vault.media.firstWhere((m) => m.id == c.rawInputs.first.mediaId);
        expect(media.mime, startsWith('audio/'));
        expect(media.durationSec, greaterThan(0));
      }
    });

    test('has a Brain Dump whose children slice the master recording', () {
      final children = vault.cards.where((c) => c.brainDumpParentId != null).toList();
      expect(children.length, greaterThanOrEqualTo(3));
      for (final child in children) {
        final master = vault.cards.firstWhere((c) => c.id == child.brainDumpParentId);
        final duration = vault.media
            .firstWhere((m) => m.id == master.rawInputs.first.mediaId)
            .durationSec!;
        final slice = child.audioSlice!;
        expect(slice.startSec, lessThan(slice.endSec), reason: child.id);
        expect(slice.endSec, lessThanOrEqualTo(duration), reason: child.id);
        expect(child.rawInputs.first.mediaId, master.rawInputs.first.mediaId);
      }
      final sorted = [...children]
        ..sort((a, b) => a.audioSlice!.startSec.compareTo(b.audioSlice!.startSec));
      for (var i = 1; i < sorted.length; i++) {
        expect(
          sorted[i].audioSlice!.startSec,
          greaterThanOrEqualTo(sorted[i - 1].audioSlice!.endSec),
        );
      }
    });

    test('has screenshots with OCR text and a palette', () {
      final shots = vault.cards.where((c) => c.modalities.contains(Modality.image)).toList();
      expect(shots.length, greaterThanOrEqualTo(3));
      for (final c in shots) {
        expect(c.ocrText, isNotEmpty, reason: c.id);
        expect(c.visualMetadata!.hexPalette, isNotEmpty, reason: c.id);
        expect(c.visualMetadata!.paletteShares!.sum, lessThanOrEqualTo(1.0 + 1e-9));
      }
    });

    test('has archived links, text notes and a comparison table', () {
      expect(
        vault.cards.where((c) => c.linkArchives?.isNotEmpty ?? false).length,
        greaterThanOrEqualTo(3),
      );
      expect(
        vault.cards
            .where((c) => c.modalities.length == 1 && c.modalities.single == Modality.text)
            .length,
        greaterThanOrEqualTo(8),
      );
      final table = vault.cards.firstWhere((c) => c.structuredTable != null).structuredTable!;
      expect(table.rows.every((r) => r.length == table.headers.length), isTrue);
    });

    test('has a person mentioned in 3 or more cards, with a dossier', () {
      final mentions = <String, int>{};
      for (final c in vault.cards) {
        for (final e in c.entities.where((e) => e.type == EntityType.person)) {
          mentions[e.name] = (mentions[e.name] ?? 0) + 1;
        }
      }
      expect(mentions.values.any((n) => n >= 3), isTrue);
      final marisol = vault.dossiers.firstWhere((d) => d.name == 'Marisol Vega');
      expect(marisol.mentionedInCardIds.length, greaterThanOrEqualTo(3));
      final ids = {for (final c in vault.cards) c.id};
      expect(ids.containsAll(marisol.mentionedInCardIds), isTrue);
    });

    test('has a contradiction pair whose quotes are real spans of the two cards', () {
      final t = vault.threads.firstWhere(
        (t) => t.relationshipType == RelationshipType.contradiction,
      );
      String body(String id) =>
          vault.cards.firstWhere((c) => c.id == id).rawInputs.map((r) => r.text ?? '').join(' ');
      expect(body(t.sourceCardId), contains(t.quotes!.sourceSpan));
      expect(body(t.targetCardId), contains(t.quotes!.targetSpan));
    });

    test('has upcoming deadlines and a goal with micro-steps', () {
      final due = vault.actionItems.where(
        (a) =>
            a.status == ActionStatus.open &&
            a.dueDate != null &&
            a.dueDate!.isAfter(vault.generatedAt),
      );
      expect(due.length, greaterThanOrEqualTo(3));
      final goal = vault.actionItems.firstWhere((a) => a.isGoal);
      expect(goal.microSteps.length, inInclusiveRange(3, 5));
      expect(goal.microSteps.every((s) => s.estimatedMinutes == 10), isTrue);
      // The steps arrive unplaced, so the Micro-Step Splitter can put them on the calendar live.
      expect(goal.microSteps.every((s) => s.scheduledSlot == null), isTrue);
    });

    test('has a concert flyer with a timed task, which the calendar places two days off', () {
      final flyer = vault.cards.firstWhere((c) => c.id == 'card_concert');
      expect(flyer.modalities, [Modality.image]);
      expect(flyer.ocrText, contains('Lantern Hall'));
      final concert = vault.actionItems.firstWhere((a) => a.sourceCardId == 'card_concert');
      expect(concert.dueGranularity, DueGranularity.time);
      expect(concert.status, ActionStatus.open);
      final now = DateTime(2026, 12, 2, 9, 41);
      final placed = vault
          .rebasedTo(now)
          .anchoredTo(now)
          .actionItems
          .firstWhere((a) => a.id == concert.id);
      expect(placed.dueDate!.toLocal(), DateTime(2026, 12, 4, 20));
    });

    test('has a note expiring within 10 minutes, and no other card can ever be deleted', () {
      final expiring = vault.cards.where((c) => c.expiresAt != null).toList();
      expect(expiring, hasLength(1));
      final wait = expiring.single.expiresAt!.difference(vault.generatedAt);
      expect(wait, greaterThan(Duration.zero));
      expect(wait, lessThanOrEqualTo(const Duration(minutes: 10)));
    });
  });

  group('integrity', () {
    test('every card is digested by the crew with a 512-d Titan V2 embedding', () {
      for (final c in vault.cards) {
        expect(c.digestion.status, DigestionStatus.indexed, reason: c.id);
        if (handDigestedIds.contains(c.id)) continue; // checked below
        expect(c.digestion.mode, DigestionMode.remote, reason: c.id);
        expect(c.headline, isNotEmpty, reason: c.id);
        expect(c.headline!.split(RegExp(r'\s+')).length, inInclusiveRange(3, 7), reason: c.id);
        expect(c.topicTags, hasLength(inInclusiveRange(2, 5)), reason: c.id);
        expect(c.moodProfile, isNotNull, reason: c.id);
        expect(c.embedding!.model, 'amazon.titan-embed-text-v2:0', reason: c.id);
        expect(c.embedding!.dims, 512, reason: c.id);
        expect(c.embedding!.vector, hasLength(512), reason: c.id);
      }
    });
    test('the memories added since the last crew run are hand-digested, with a hash embedding', () {
      final ids = {for (final c in vault.cards) c.id};
      expect(ids, containsAll(handDigestedIds));
      for (final c in vault.cards.where((c) => handDigestedIds.contains(c.id))) {
        expect(c.digestion.status, DigestionStatus.indexed, reason: c.id);
        expect(c.digestion.mode, DigestionMode.local, reason: c.id);
        expect(c.headline!.split(RegExp(r'\s+')).length, inInclusiveRange(3, 7), reason: c.id);
        expect(c.topicTags, hasLength(inInclusiveRange(2, 5)), reason: c.id);
        expect(c.moodProfile, isNotNull, reason: c.id);
        expect(c.embedding!.model, HashEmbedding.model, reason: c.id);
      }
    });

    test('threads have no self links and no duplicate pairs, and point at real cards', () {
      final ids = {for (final c in vault.cards) c.id};
      final pairs = <String>{};
      for (final t in vault.threads) {
        expect(t.sourceCardId, isNot(t.targetCardId));
        expect(ids, containsAll([t.sourceCardId, t.targetCardId]));
        final pair = ([t.sourceCardId, t.targetCardId]..sort()).join('|');
        expect(pairs.add('${t.relationshipType.name}:$pair'), isTrue, reason: t.id);
      }
    });

    test('actions and notifications point at real cards', () {
      final ids = {for (final c in vault.cards) c.id};
      for (final a in vault.actionItems) {
        expect(ids, contains(a.sourceCardId));
      }
      for (final n in vault.notifications) {
        expect(ids, contains(n.sourceCardId));
      }
    });

    test('is English only, with no emoji and no middots', () {
      final text = jsonEncode(raw);
      expect(
        RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true).hasMatch(text),
        isFalse,
      );
      expect(text.contains('\u00b7'), isFalse);
    });
  });

  group('HashEmbedding', () {
    test('is deterministic, unit length and related texts score higher', () {
      final a = HashEmbedding.embed('slow roasted tomatoes with thyme');
      expect(a, HashEmbedding.embed('slow roasted tomatoes with thyme'));
      final norm = a.fold<double>(0, (s, x) => s + x * x);
      expect(norm, closeTo(1.0, 0.01));
      final related = HashEmbedding.cosine(a, HashEmbedding.embed('roasted tomatoes and thyme'));
      final unrelated = HashEmbedding.cosine(
        a,
        HashEmbedding.embed('flight to Lisbon on Saturday'),
      );
      expect(related, greaterThan(unrelated));
    });

    test('empty text is the zero vector', () {
      expect(HashEmbedding.embed('').every((x) => x == 0), isTrue);
      expect(HashEmbedding.cosine(HashEmbedding.embed(''), HashEmbedding.embed('hello world')), 0);
    });
  });
}
