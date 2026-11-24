import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vesper/data/cards/capture_draft.dart';
import 'package:vesper/data/cards/card_repository.dart';
import 'package:vesper/data/db/vesper_database.dart';
import 'package:vesper/data/media/media_store.dart';
import 'package:vesper/features/capture/context_stamper.dart';
import 'package:vesper/features/stream/quiet_timestamp.dart';
import 'package:vesper_core/vesper_core.dart';

class _Position implements PositionProvider {
  _Position(this.value, {this.delay = Duration.zero});

  final ApproxPosition? value;
  final Duration delay;
  Duration? askedWith;

  @override
  Future<ApproxPosition?> current({required Duration timeout}) async {
    askedWith = timeout;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return value;
  }
}

class _Api implements ContextApi {
  _Api(this.result, {this.error, this.hang = false});

  final ContextLookup? result;
  final Object? error;
  final bool hang;
  final calls = <ApproxPosition>[];

  @override
  Future<ContextLookup?> lookup(ApproxPosition position) async {
    calls.add(position);
    if (hang) return Completer<ContextLookup?>().future;
    if (error != null) throw error!;
    return result;
  }
}

void main() {
  const place = ContextLookup(
    locationName: 'Santo Domingo',
    weatherCondition: WeatherCondition.rain,
    tempC: 27,
    timezone: 'America/Santo_Domingo',
  );

  group('ContextStamper', () {
    ContextStamper make(
      PositionProvider position,
      ContextApi api,
      List<(String, ContextLookup)> patches, {
      Duration timeout = const Duration(seconds: 8),
    }) => ContextStamper(
      position: position,
      api: api,
      timeout: timeout,
      patch: (id, lookup) async => patches.add((id, lookup)),
    );

    test('looks up the place and patches the card', () async {
      final patches = <(String, ContextLookup)>[];
      final api = _Api(place);
      final stamped = await make(
        _Position(const ApproxPosition(18.4861, -69.9312)),
        api,
        patches,
      ).stamp('card1');
      expect(stamped, isTrue);
      expect(patches.single.$1, 'card1');
      expect(patches.single.$2.locationName, 'Santo Domingo');
      // Only the rounded position reaches the API.
      expect(api.calls.single.latitude, 18.49);
      expect(api.calls.single.longitude, -69.93);
    });

    test('asks the position provider to give up within 8 seconds', () async {
      final position = _Position(null);
      await make(position, _Api(place), []).stamp('c');
      expect(position.askedWith, const Duration(seconds: 8));
    });

    test(
      'permission denied or service off: the card keeps its time-only stamp, no error',
      () async {
        final patches = <(String, ContextLookup)>[];
        expect(await make(_Position(null), _Api(place), patches).stamp('c'), isFalse);
        expect(patches, isEmpty);
      },
    );

    test('a failed or empty lookup changes nothing', () async {
      final patches = <(String, ContextLookup)>[];
      const here = ApproxPosition(1, 2);
      expect(await make(_Position(here), _Api(null), patches).stamp('c'), isFalse);
      expect(await make(_Position(here), _Api(const ContextLookup()), patches).stamp('c'), isFalse);
      expect(
        await make(_Position(here), _Api(null, error: StateError('offline')), patches).stamp('c'),
        isFalse,
      );
      expect(patches, isEmpty);
    });

    test('a lookup that takes longer than the limit is abandoned', () async {
      final patches = <(String, ContextLookup)>[];
      final stamped = await make(
        _Position(const ApproxPosition(1, 2)),
        _Api(null, hang: true),
        patches,
        timeout: const Duration(milliseconds: 80),
      ).stamp('c');
      expect(stamped, isFalse);
      expect(patches, isEmpty);
    });

    test('a slow position fix counts against the same limit', () async {
      final patches = <(String, ContextLookup)>[];
      final stamped = await make(
        _Position(const ApproxPosition(1, 2), delay: const Duration(milliseconds: 300)),
        _Api(place),
        patches,
        timeout: const Duration(milliseconds: 80),
      ).stamp('c');
      expect(stamped, isFalse);
      expect(patches, isEmpty);
    });

    test('a patch that throws is swallowed', () async {
      final stamper = ContextStamper(
        position: _Position(const ApproxPosition(1, 2)),
        api: _Api(place),
        patch: (_, _) async => throw StateError('vault closed'),
      );
      expect(await stamper.stamp('c'), isFalse);
    });
  });

  test('positions are rounded to about a kilometer', () {
    final p = const ApproxPosition(18.486134, -69.931212).rounded();
    expect((p.latitude, p.longitude), (18.49, -69.93));
  });

  group('HttpContextApi', () {
    test('posts rounded coordinates to /v1/context and parses the reply', () async {
      late http.Request seen;
      final client = MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({
            'locationName': 'Madrid',
            'weatherCondition': 'partly_cloudy',
            'tempC': 12.5,
            'timezone': 'Europe/Madrid',
          }),
          200,
        );
      });
      final api = HttpContextApi(baseUrl: 'https://api.example.com/', client: client);
      final lookup = await api.lookup(const ApproxPosition(40.42, -3.7));
      expect(seen.url.toString(), 'https://api.example.com/v1/context');
      expect(seen.method, 'POST');
      expect(jsonDecode(seen.body), {'lat': 40.42, 'lon': -3.7});
      expect(lookup!.locationName, 'Madrid');
      expect(lookup.weatherCondition, WeatherCondition.partlyCloudy);
      expect(lookup.tempC, 12.5);
    });

    test('errors and an empty base URL give null without a request', () async {
      var requests = 0;
      final failing = HttpContextApi(
        baseUrl: 'https://api.example.com',
        client: MockClient((_) async {
          requests++;
          return http.Response('nope', 500);
        }),
      );
      expect(await failing.lookup(const ApproxPosition(1, 2)), isNull);

      final unset = HttpContextApi(
        baseUrl: '',
        client: MockClient((_) async {
          requests++;
          return http.Response('{}', 200);
        }),
      );
      expect(await unset.lookup(const ApproxPosition(1, 2)), isNull);
      expect(requests, 1, reason: 'only the first call reached the network');
    });
  });

  group('CardRepository.patchContextStamp', () {
    late VesperDatabase db;
    late CardRepository repo;
    final now = DateTime.utc(2026, 11, 24, 20, 10);

    setUp(() {
      db = VesperDatabase(NativeDatabase.memory());
      repo = CardRepository(db, MediaStore(db));
    });
    tearDown(() => db.close());

    Future<MemoryCard> capture() => repo.insertCapture(
      const CaptureDraft(text: 'Coffee by the water'),
      now: now,
      utcOffset: const Duration(hours: -4),
      id: 'c1',
    );

    test('adds place, weather and temperature and keeps the time-only fields', () async {
      final before = await capture();
      expect(stampSentence(before.contextStamp), isNull);

      await repo.patchContextStamp(
        'c1',
        locationName: 'Santo Domingo',
        weatherCondition: WeatherCondition.rain,
        tempC: 27,
        timezone: 'America/Santo_Domingo',
      );
      final after = (await repo.get('c1'))!;
      expect(after.contextStamp.locationName, 'Santo Domingo');
      expect(after.contextStamp.weatherCondition, WeatherCondition.rain);
      expect(after.contextStamp.tempC, 27);
      expect(after.contextStamp.dayOfWeek, before.contextStamp.dayOfWeek);
      expect(after.contextStamp.timeOfDay, '16:10');
      expect(after.contextStamp.utcOffsetMinutes, -240);
      expect(stampSentence(after.contextStamp), 'In Santo Domingo, 27 degrees and raining');
    });

    test('never stores raw coordinates on the card', () async {
      await capture();
      await repo.patchContextStamp('c1', locationName: 'Santo Domingo', tempC: 27);
      final row = await db.select(db.cards).getSingle();
      final stored = jsonEncode([row.contextStamp, row.derived]).toLowerCase();
      for (final key in ['lat', 'lon', 'coord', 'position']) {
        expect(stored.contains(key), isFalse, reason: key);
      }
    });

    test('the place becomes searchable', () async {
      await capture();
      await repo.patchContextStamp('c1', locationName: 'Santo Domingo');
      final hits = await db
          .customSelect("SELECT card_id FROM cards_fts WHERE cards_fts MATCH 'Domingo'")
          .get();
      expect(hits.map((r) => r.read<String>('card_id')), ['c1']);
    });

    test('it only adds: a known timezone and earlier values stay', () async {
      await capture();
      await repo.patchContextStamp('c1', locationName: 'Santo Domingo', timezone: 'America/A');
      await repo.patchContextStamp('c1', tempC: 20, timezone: 'America/B');
      final stamp = (await repo.get('c1'))!.contextStamp;
      expect(stamp.locationName, 'Santo Domingo');
      expect(stamp.tempC, 20);
      expect(stamp.timezone, 'America/A');
    });

    test('a card that no longer exists is left alone', () async {
      await repo.patchContextStamp('ghost', locationName: 'Nowhere');
      expect(await repo.count(), 0);
    });
  });
}
