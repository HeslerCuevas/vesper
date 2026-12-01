import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dart_mcp/client.dart';
import 'package:dart_mcp/stdio.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';
import 'package:vesper_vault_mcp/vesper_vault_mcp.dart';

final _seed = File('../../app/assets/seed/guest_vault.json');
final _contracts = Directory('../../contracts');

/// What the bundled Guest Vault holds, read from the file so a new seed memory never makes these
/// tests stale.
final _vault = jsonDecode(_seed.readAsStringSync()) as Map<String, Object?>;
final _cardRows = (_vault['cards']! as List).cast<Map<String, Object?>>();
final _total = _cardRows.length;
final _permanent = _cardRows.where((c) => c['expiresAt'] == null).length;
final _imageIds = [
  for (final c in _cardRows)
    if ((c['modalities']! as List).contains('image')) c['id']! as String,
];

/// A client wired to a [VesperVaultServer] in the same process.
class _Session {
  _Session._(this.client, this.connection, this.server);

  final MCPClient client;
  final ServerConnection connection;
  final VesperVaultServer server;

  static Future<_Session> open(File vault, {bool schemas = true}) async {
    final controller = StreamChannelController<String>();
    final server = VesperVaultServer(
      controller.foreign,
      source: VaultSource(vault, contracts: schemas ? ContractSchemas.load(_contracts) : null),
    );
    final client = MCPClient(Implementation(name: 'test client', version: '0.0.1'));
    final connection = client.connectServer(controller.local);
    final init = await connection.initialize(
      InitializeRequest(
        protocolVersion: ProtocolVersion.latestSupported,
        capabilities: client.capabilities,
        clientInfo: client.implementation,
      ),
    );
    expect(init.capabilities.tools, isNotNull);
    connection.notifyInitialized();
    return _Session._(client, connection, server);
  }

  Future<CallToolResult> call(String name, [Map<String, Object?> args = const {}]) =>
      connection.callTool(CallToolRequest(name: name, arguments: args));

  /// Calls a tool that must succeed and returns its structured result.
  Future<Map<String, Object?>> ok(String name, [Map<String, Object?> args = const {}]) async {
    final result = await call(name, args);
    expect(result.isError, isNot(true), reason: '$name: ${_text(result)}');
    return result.structuredContent!;
  }

  Future<void> close() async {
    await client.shutdown();
  }
}

String _text(CallToolResult r) => r.content.whereType<TextContent>().map((c) => c.text).join();

List<Map<String, Object?>> _rows(Object? value) => (value! as List).cast<Map<String, Object?>>();

void main() {
  late _Session s;
  setUp(() async => s = await _Session.open(_seed));
  tearDown(() => s.close());

  test('exposes exactly the six read-only tools', () async {
    final tools = (await s.connection.listTools(ListToolsRequest())).tools;
    expect(tools.map((t) => t.name), unorderedEquals(VesperVaultServer.toolNames));
    expect(tools, hasLength(6));
    for (final t in tools) {
      expect(t.toolAnnotations?.readOnlyHint, isTrue, reason: t.name);
      expect(t.toolAnnotations?.destructiveHint, isFalse, reason: t.name);
      expect(t.toolAnnotations?.idempotentHint, isTrue, reason: t.name);
    }
  });

  group('vault_stats', () {
    test('counts the Guest Vault', () async {
      final r = await s.ok('vault_stats');
      expect(r['cards'], _total);
      expect(r['threads'], (_vault['threads']! as List).length);
      expect(r['actionItems'], (_vault['actionItems']! as List).length);
      expect(r['dossiers'], (_vault['dossiers']! as List).length);
      expect(r['goals'], 1);
      expect(r['pinned'], 1);
      expect(r['withExpiry'], 1);
      expect(r['permanent'], _permanent);
      expect(r['brainDumpChildren'], 3);
      expect((r['cardsByModality']! as Map)['audio'], greaterThanOrEqualTo(7));
      expect(r['seedVersion'], _vault['seedVersion']);
    });
  });

  group('list_cards', () {
    test('lists newest first with a total', () async {
      final r = await s.ok('list_cards');
      final cards = _rows(r['cards']);
      expect(r['total'], _total);
      final times = [for (final c in cards) DateTime.parse(c['createdAt']! as String)];
      final newestFirst = <DateTime>[...times]..sort((a, b) => b.compareTo(a));
      expect(times, orderedEquals(newestFirst));
      expect(cards.first['id'], 'card_parking');
    });

    test('filters by modality', () async {
      final r = await s.ok('list_cards', {'modality': 'image'});
      expect(_rows(r['cards']).map((c) => c['id']), unorderedEquals(_imageIds));
    });

    test('filters by age, measured at the vault date', () async {
      final r = await s.ok('list_cards', {'minAgeDays': 150});
      final ids = _rows(r['cards']).map((c) => c['id']).toSet();
      expect(ids, containsAll(['card_harbor', 'card_idea', 'card_print_fair']));
      expect(ids, isNot(contains('card_rain')));
      expect(ids, isNot(contains('card_worth'))); // 100 days old

      final recent = await s.ok('list_cards', {'maxAgeDays': 1});
      expect(_rows(recent['cards']).map((c) => c['id']), contains('card_rain'));
      expect(_rows(recent['cards']).map((c) => c['id']), isNot(contains('card_cup')));
    });

    test('ages follow "asOf"', () async {
      final r = await s.ok('list_cards', {'asOf': '2027-05-23', 'maxAgeDays': 1000, 'limit': 1});
      final card = _rows(r['cards']).single;
      expect(card['ageDays'] as num, greaterThan(150));
    });

    test('filters by pinned', () async {
      final pinned = await s.ok('list_cards', {'pinned': true});
      expect(_rows(pinned['cards']).map((c) => c['id']), ['card_worth']);
      final unpinned = await s.ok('list_cards', {'pinned': false});
      expect(unpinned['total'], _total - 1);
    });

    test('limits the result and says how many matched', () async {
      final r = await s.ok('list_cards', {'limit': 5});
      expect(_rows(r['cards']), hasLength(5));
      expect(r['returned'], 5);
      expect(r['total'], _total);
    });

    test('rejects an unknown modality', () async {
      final r = await s.call('list_cards', {'modality': 'hologram'});
      expect(r.isError, isTrue);
      expect(_text(r), contains('modality'));
    });
  });

  group('get_card', () {
    test('returns a card with its threads, actions and dossiers', () async {
      final r = await s.ok('get_card', {'id': 'card_coffee_new'});
      final card = r['card']! as Map<String, Object?>;
      // The crew wrote this headline; the test follows whatever the seed holds.
      final seeded =
          (jsonDecode(_seed.readAsStringSync()) as Map<String, dynamic>)['cards'] as List;
      final expected = seeded.cast<Map<String, dynamic>>().firstWhere(
        (c) => c['id'] == card['id'],
      )['headline'];
      expect(card['headline'], expected);
      expect(card['headline'], startsWith('Evening espresso with Teo'));
      expect(_rows(r['threads']).single['relationshipType'], 'contradiction');
      expect(_rows(r['dossiers']).map((d) => d['name']), ['Teo Alvarez']);
    });

    test('leaves the embedding vector out unless asked', () async {
      final slim = (await s.ok('get_card', {'id': 'card_rain'}))['card']! as Map<String, Object?>;
      expect((slim['embedding']! as Map)['omitted'], isTrue);
      expect(jsonEncode(slim), isNot(contains('"vector"')));

      final full =
          (await s.ok('get_card', {'id': 'card_rain', 'includeEmbedding': true}))['card']!
              as Map<String, Object?>;
      expect(((full['embedding']! as Map)['vector']! as List), hasLength(512));
    });

    test('lists the children of a Brain Dump', () async {
      final r = await s.ok('get_card', {'id': 'card_dump'});
      expect(
        r['children'],
        unorderedEquals(['card_dump_dentist', 'card_dump_gift', 'card_dump_shelf']),
      );
    });

    test('reports an unknown id and a missing id as errors', () async {
      final unknown = await s.call('get_card', {'id': 'nope'});
      expect(unknown.isError, isTrue);
      final missing = await s.call('get_card');
      expect(missing.isError, isTrue);
    });
  });

  group('validate_vault', () {
    test('passes the Guest Vault, schema and invariants', () async {
      final r = await s.ok('validate_vault');
      expect(r['valid'], isTrue);
      expect((r['schema']! as Map)['checked'], isTrue);
      expect((r['schema']! as Map)['errors'], isEmpty);
      expect((r['invariants']! as Map)['violations'], isEmpty);
    });

    test('reports schema errors and invariant violations separately', () async {
      final doc = jsonDecode(_seed.readAsStringSync()) as Map<String, dynamic>;
      // An invariant break the schema cannot see: a thread that links a card to itself.
      final threads = (doc['threads'] as List).cast<Map<String, dynamic>>();
      threads.add({...threads.first, 'id': 'self', 'targetCardId': threads.first['sourceCardId']});
      // A schema break: an id with a space in it.
      (doc['cards'] as List).cast<Map<String, dynamic>>().first['id'] = 'has space';
      final file = File(
        '${Directory.systemTemp.path}/vesper_broken_${DateTime.now().microsecondsSinceEpoch}.json',
      )..writeAsStringSync(jsonEncode(doc));
      addTearDown(file.deleteSync);

      final broken = await _Session.open(file);
      addTearDown(broken.close);
      final r = await broken.ok('validate_vault');
      expect(r['valid'], isFalse);
      expect((r['schema']! as Map)['errors'], isNotEmpty);
      final codes = _rows((r['invariants']! as Map)['violations']).map((v) => v['code']);
      expect(codes, contains('thread_self_link'));
    });

    test('describes a file that is not JSON instead of crashing', () async {
      final file = File(
        '${Directory.systemTemp.path}/vesper_garbage_${DateTime.now().microsecondsSinceEpoch}.json',
      )..writeAsStringSync('{ not json');
      addTearDown(file.deleteSync);
      final broken = await _Session.open(file);
      addTearDown(broken.close);
      final r = await broken.ok('validate_vault');
      expect(r['valid'], isFalse);
      expect(r['parseError'], contains('not valid JSON'));
      // The other tools say so plainly rather than throwing.
      final stats = await broken.call('vault_stats');
      expect(stats.isError, isTrue);
    });

    test('skips the schema pass, and says so, when contracts are unavailable', () async {
      final bare = await _Session.open(_seed, schemas: false);
      addTearDown(bare.close);
      final r = await bare.ok('validate_vault');
      expect((r['schema']! as Map)['checked'], isFalse);
      expect(r['valid'], isTrue);
    });
  });

  group('preview_decay', () {
    test('at the vault date, fresh cards are crisp and old ones are misted', () async {
      final r = await s.ok('preview_decay', {'at': '2026-11-23T22:00:00Z', 'limit': 500});
      final byId = {for (final c in _rows(r['mostMisted'])) c['id']! as String: c};
      expect(byId['card_rain']!['prominence'], 1.0);
      expect(byId['card_harbor']!['prominence'], Decay.floorProminence);
      expect(byId['card_harbor']!['primaryTextAlpha'], 0.55);
      expect(byId['card_harbor']!['secondaryTextAlpha'], 0.85);
      expect(r['atFloor'], greaterThan(5));
    });

    test('a pinned card never decays, whatever the date', () async {
      final r = await s.ok('preview_decay', {'at': '2040-01-01', 'limit': 500});
      final worth = _rows(r['mostMisted']).firstWhere((c) => c['id'] == 'card_worth');
      expect(worth['prominence'], 1.0);
      expect(worth['mistIntensity'], 0.0);
    });

    test('lists the most misted first', () async {
      final r = await s.ok('preview_decay', {'at': '2027-01-01', 'limit': 500});
      final p = [for (final c in _rows(r['mostMisted'])) c['prominence']! as num];
      final ascending = <num>[...p]..sort();
      expect(p, orderedEquals(ascending));
      expect(r['note'], contains('Nothing is ever deleted'));
    });

    test('matches vesper_core exactly', () async {
      final vault = VaultSnapshot.fromJson(
        jsonDecode(_seed.readAsStringSync()) as Map<String, dynamic>,
      );
      final at = DateTime.utc(2026, 12, 10, 8);
      final r = await s.ok('preview_decay', {'at': at.toIso8601String(), 'limit': 500});
      for (final row in _rows(r['mostMisted'])) {
        final card = vault.cards.firstWhere((c) => c.id == row['id']);
        expect(row['prominence'], closeTo(Decay.ofCard(card, now: at), 1e-4));
      }
    });

    test('needs a valid date', () async {
      expect((await s.call('preview_decay')).isError, isTrue);
      expect((await s.call('preview_decay', {'at': 'next tuesday'})).isError, isTrue);
    });
  });

  group('preview_expiry', () {
    test('before the deadline the note is pending, after it the note would dissolve', () async {
      final early = await s.ok('preview_expiry', {'at': '2026-11-23T22:03:00Z'});
      expect(early['wouldDissolve'], isEmpty);
      final pending = _rows(early['stillPending']).single;
      expect(pending['id'], 'card_parking');
      expect(pending['remainingMinutes'], 5);

      final late = await s.ok('preview_expiry', {'at': '2026-11-23T22:08:00Z'});
      expect(_rows(late['wouldDissolve']).map((c) => c['id']), ['card_parking']);
      expect(late['stillPending'], isEmpty);
    });

    test('permanent cards never appear, however far ahead you look', () async {
      final r = await s.ok('preview_expiry', {'at': '2099-01-01'});
      expect(_rows(r['wouldDissolve']), hasLength(1));
      expect(r['permanent'], _permanent);
    });

    test('needs a valid date', () async {
      expect((await s.call('preview_expiry')).isError, isTrue);
    });
  });

  group('read-only', () {
    test('no tool changes the vault file', () async {
      final before = _seed.readAsBytesSync();
      final modified = _seed.lastModifiedSync();
      for (final name in VesperVaultServer.toolNames) {
        await s.call(name, {'id': 'card_rain', 'at': '2027-01-01'});
      }
      expect(_seed.readAsBytesSync(), before);
      expect(_seed.lastModifiedSync(), modified);
    });

    test('the server source has no way to write', () {
      final offenders = <String>[];
      final write = RegExp(
        r'writeAs(String|Bytes)|openWrite|\.delete(Sync)?\(|\.createSync\(|\.create\(\s*recursive|Process\.(run|start)|FileMode\.(write|append)',
      );
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (write.hasMatch(lines[i])) offenders.add('${f.path}:${i + 1}');
        }
      }
      expect(offenders, isEmpty);
    });
  });

  test('works end to end as a real stdio process (dart run)', () async {
    final process = await Process.start(Platform.resolvedExecutable, [
      'run',
      'bin/vesper_vault_mcp.dart',
      '--vault',
      _seed.path,
    ]);
    addTearDown(process.kill);
    unawaited(process.stderr.drain<void>());
    final client = MCPClient(Implementation(name: 'stdio test client', version: '0.0.1'));
    final connection = client.connectServer(
      stdioChannel(input: process.stdout, output: process.stdin),
    );
    final init = await connection
        .initialize(
          InitializeRequest(
            protocolVersion: ProtocolVersion.latestSupported,
            capabilities: client.capabilities,
            clientInfo: client.implementation,
          ),
        )
        .timeout(const Duration(seconds: 60));
    expect(init.serverInfo.name, 'vesper-vault');
    connection.notifyInitialized();
    final tools = await connection.listTools(ListToolsRequest());
    expect(tools.tools, hasLength(6));
    final stats = await connection.callTool(CallToolRequest(name: 'vault_stats'));
    expect(stats.structuredContent!['cards'], _total);
    final valid = await connection.callTool(CallToolRequest(name: 'validate_vault'));
    expect(valid.structuredContent!['valid'], isTrue, reason: 'contracts/ is found automatically');
    await client.shutdown();
  }, timeout: const Timeout(Duration(minutes: 2)));
}
