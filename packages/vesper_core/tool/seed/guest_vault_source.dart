import 'dart:typed_data';

import 'package:vesper_core/vesper_core.dart';

import 'media_writer.dart';

/// The hand-digested Guest Vault v0 (spec 01 task 9.1 and 9.2), authored as typed Dart.
///
/// Why Dart and not YAML: the models validate every field at compile time, the builder
/// computes embeddings, palettes and time offsets, and no YAML dependency is needed.
/// Everything is fictional: invented people, invented places, no trademarks.
///
/// Time is authored relative to [generatedAt]. `SeedImporter` shifts every timestamp by
/// `importTime - generatedAt`, so "today", "3 days ago", "3 weeks ago" and "6 months
/// ago" stay true on any date (Requirement 6.3).
final DateTime generatedAt = DateTime.utc(2026, 11, 23, 22);

/// The seed schema version. Bump it when the content changes so an existing vault is
/// offered the new seed.
const int seedVersion = 4;

/// Memories added after the crew last digested the seed (spec 04, task 12.1). The committed seed has
/// their hand-digested fields and a local hash embedding until `npm run seed` digests them with
/// the Seance Crew and Titan V2, which turns them into ordinary seed memories.
const Set<String> handDigestedIds = {
  'card_gym',
  'card_pricing',
  'card_carlos_voice',
  'card_resto_pilar',
  'card_resto_dumpling',
  'card_resto_mill',
  'card_site',
  'card_concert',
};

/// UTC-4 (Santo Domingo), the stamp's local clock.
const int _offsetMinutes = -240;

DateTime ago({int d = 0, int h = 0, int m = 0}) =>
    generatedAt.subtract(Duration(days: d, hours: h, minutes: m));

DateTime ahead({int d = 0, int h = 0, int m = 0}) =>
    generatedAt.add(Duration(days: d, hours: h, minutes: m));

ContextStamp _stamp(DateTime when, {String? place, WeatherCondition? weather, double? temp}) {
  final local = when.add(const Duration(minutes: _offsetMinutes));
  String two(int n) => n.toString().padLeft(2, '0');
  return ContextStamp(
    locationName: place,
    weatherCondition: weather,
    tempC: temp,
    dayOfWeek: DayOfWeek.values[local.weekday - 1],
    timeOfDay: '${two(local.hour)}:${two(local.minute)}',
    utcOffsetMinutes: _offsetMinutes,
    timezone: 'America/Santo_Domingo',
  );
}

/// Everything the builder needs to write: the snapshot plus the media bytes.
class SeedBundle {
  SeedBundle(this.snapshot, this.media);

  final VaultSnapshot snapshot;

  /// Media file name (relative to the seed folder) to bytes.
  final Map<String, Uint8List> media;
}

class _Media {
  _Media(this.id, this.file, this.mime, this.bytes, {this.width, this.height, this.durationSec});

  final String id;
  final String file;
  final String mime;
  final Uint8List bytes;
  final int? width;
  final int? height;
  final double? durationSec;
}

class _Image {
  _Image(this.media, this.raster);

  final _Media media;
  final Raster raster;
}

// ------------------------------------------------------------------ generated images

const _names = <int, String>{
  0x1B2A41: 'deep navy',
  0xF4F1EA: 'warm white',
  0x2A9D8F: 'teal',
  0x8D99AE: 'slate grey',
  0xF6F1E7: 'cream',
  0x3B3A36: 'charcoal',
  0xB5651D: 'amber',
  0xE8E4D4: 'pale sand',
  0x5B7F4F: 'moss green',
  0x8FAF7A: 'sage',
  0x4F7CAC: 'lake blue',
  0xC8553D: 'clay red',
  0x2B1B4A: 'deep purple',
  0x6A3FB5: 'violet',
  0xE9E2F7: 'lavender white',
  0xB993F0: 'orchid',
};

_Image _flightImage() {
  final r = Raster(720, 420, 0x1B2A41)
    ..card(40, 40, 640, 340, 0xF4F1EA, radius: 14)
    ..fill(40, 120, 640, 64, 0x2A9D8F)
    ..textLine(70, 64, 260, 14, 0x8D99AE, 1)
    ..textLine(70, 90, 180, 10, 0x8D99AE, 2)
    ..textLine(70, 140, 300, 22, 0xF4F1EA, 3)
    ..textLine(70, 210, 220, 16, 0x1B2A41, 4)
    ..textLine(70, 244, 360, 12, 0x8D99AE, 5)
    ..textLine(70, 270, 300, 12, 0x8D99AE, 6)
    ..textLine(70, 296, 260, 12, 0x8D99AE, 7)
    ..fill(500, 214, 150, 130, 0x1B2A41);
  final bytes = r.encodePng();
  return _Image(
    _Media(
      'media_img_flight',
      'media/boarding-pass.png',
      'image/png',
      bytes,
      width: 720,
      height: 420,
    ),
    r,
  );
}

_Image _receiptImage() {
  final r = Raster(600, 800, 0xE8E4D4)
    ..card(70, 40, 460, 720, 0xF6F1E7, radius: 8)
    ..fill(110, 80, 380, 26, 0x3B3A36)
    ..textLine(110, 130, 300, 10, 0x3B3A36, 11)
    ..textLine(110, 156, 240, 10, 0x3B3A36, 12)
    ..fill(110, 200, 380, 2, 0x3B3A36)
    ..textLine(110, 224, 360, 12, 0x3B3A36, 13)
    ..textLine(110, 256, 300, 12, 0x3B3A36, 14)
    ..textLine(110, 288, 330, 12, 0x3B3A36, 15)
    ..fill(110, 340, 380, 2, 0x3B3A36)
    ..fill(110, 380, 380, 44, 0xB5651D)
    ..textLine(110, 470, 280, 10, 0x3B3A36, 16)
    ..textLine(110, 496, 200, 10, 0x3B3A36, 17);
  final bytes = r.encodePng();
  return _Image(
    _Media(
      'media_img_receipt',
      'media/framing-receipt.png',
      'image/png',
      bytes,
      width: 600,
      height: 800,
    ),
    r,
  );
}

_Image _trailImage() {
  final r = Raster(720, 480, 0xE8E4D4)
    ..card(30, 30, 660, 420, 0x8FAF7A, radius: 10)
    ..card(60, 70, 300, 200, 0x5B7F4F, radius: 40)
    ..card(380, 190, 280, 220, 0x5B7F4F, radius: 50)
    ..card(470, 60, 170, 90, 0x4F7CAC, radius: 30)
    ..fill(120, 300, 460, 6, 0xC8553D)
    ..fill(574, 300, 6, 90, 0xC8553D)
    ..fill(300, 384, 280, 6, 0xC8553D)
    ..fill(300, 270, 6, 120, 0xC8553D)
    ..circle(120, 303, 10, 0xC8553D)
    ..circle(300, 273, 10, 0xC8553D);
  final bytes = r.encodePng();
  return _Image(
    _Media('media_img_trail', 'media/trail-map.png', 'image/png', bytes, width: 720, height: 480),
    r,
  );
}

/// A dark purple landing page: a violet hero band, a pale headline, a button and a row of cards.
_Image _siteImage() {
  final r = Raster(720, 440, 0x2B1B4A)
    ..fill(0, 0, 720, 44, 0x1F1237)
    ..textLine(28, 16, 120, 12, 0xE9E2F7, 31)
    ..fill(40, 70, 640, 150, 0x6A3FB5)
    ..textLine(70, 100, 360, 26, 0xE9E2F7, 32)
    ..textLine(70, 144, 280, 14, 0xB993F0, 33)
    ..card(70, 176, 130, 34, 0xB993F0, radius: 10)
    ..card(40, 250, 200, 150, 0x1F1237, radius: 12)
    ..card(260, 250, 200, 150, 0x1F1237, radius: 12)
    ..card(480, 250, 200, 150, 0x1F1237, radius: 12)
    ..textLine(60, 276, 120, 12, 0xE9E2F7, 34)
    ..textLine(280, 276, 120, 12, 0xE9E2F7, 35)
    ..textLine(500, 276, 120, 12, 0xE9E2F7, 36);
  final bytes = r.encodePng();
  return _Image(
    _Media('media_img_site', 'media/purple-site.png', 'image/png', bytes, width: 720, height: 440),
    r,
  );
}

VisualMetadata _visual(Raster r, List<String> layoutTags) {
  final top = r.shares().where((e) => e.value > 0.01).take(4).toList();
  return VisualMetadata(
    dominantColors: [for (final e in top) _names[e.key] ?? hex(e.key)],
    hexPalette: [for (final e in top) hex(e.key)],
    paletteShares: [for (final e in top) double.parse(e.value.toStringAsFixed(3))],
    layoutTags: layoutTags,
  );
}

/// A concert flyer: a dark poster with a clay-red banner, a cream headline and the details in
/// grey lines. It carries no date, because the concert's day is placed by the calendar when the
/// vault is imported (`SeedAnchors.guestVaultActions`).
_Image _flyerImage() {
  final r = Raster(600, 800, 0x24201C)
    ..fill(0, 0, 600, 28, 0xC8553D)
    ..fill(0, 772, 600, 28, 0xC8553D)
    ..card(60, 90, 480, 120, 0xC8553D, radius: 10)
    ..textLine(90, 120, 400, 30, 0xF6F1E7, 41)
    ..textLine(90, 166, 280, 16, 0xF6F1E7, 42)
    ..circle(300, 400, 120, 0xF6F1E7)
    ..circle(300, 400, 84, 0x24201C)
    ..circle(300, 400, 30, 0xC8553D)
    ..textLine(90, 570, 420, 18, 0xF6F1E7, 43)
    ..textLine(90, 610, 340, 14, 0x8D99AE, 44)
    ..textLine(90, 640, 380, 14, 0x8D99AE, 45)
    ..textLine(90, 690, 260, 14, 0x8D99AE, 46);
  final bytes = r.encodePng();
  return _Image(
    _Media(
      'media_img_flyer',
      'media/concert-flyer.png',
      'image/png',
      bytes,
      width: 600,
      height: 800,
    ),
    r,
  );
}

// ------------------------------------------------------------------ the vault

SeedBundle buildGuestVault() {
  final media = <_Media>[];
  _Media addAudio(String id, String file, double seconds, List<Burst> bursts, int seed) {
    final m = _Media(
      id,
      file,
      'audio/wav',
      synthVoiceWav(durationSec: seconds, bursts: bursts, seed: seed),
      durationSec: seconds,
    );
    media.add(m);
    return m;
  }

  // Voice clips: the bursts line up with the transcript segments below.
  final walk = addAudio('media_audio_walk', 'media/walk-home.wav', 12, [
    (start: 0.6, end: 3.4),
    (start: 4.2, end: 8.0),
    (start: 8.8, end: 11.6),
  ], 101);
  final standup = addAudio('media_audio_standup', 'media/standup.wav', 18, [
    (start: 0.8, end: 5.6),
    (start: 6.6, end: 11.4),
    (start: 12.4, end: 17.0),
  ], 102);
  final apartments = addAudio('media_audio_apartments', 'media/apartments.wav', 12, [
    (start: 0.6, end: 4.2),
    (start: 4.8, end: 8.4),
    (start: 9.0, end: 11.6),
  ], 103);
  final dump = addAudio('media_audio_dump', 'media/brain-dump.wav', 36, [
    (start: 1.0, end: 5.5),
    (start: 6.0, end: 10.8),
    (start: 12.0, end: 16.2),
    (start: 16.8, end: 22.0),
    (start: 24.0, end: 28.4),
    (start: 29.2, end: 35.0),
  ], 104);
  final oldVoice = addAudio('media_audio_idea', 'media/quiet-app-idea.wav', 14, [
    (start: 0.6, end: 4.4),
    (start: 5.2, end: 9.0),
    (start: 9.8, end: 13.4),
  ], 105);

  final carlosCall = addAudio('media_audio_carlos', 'media/carlos-call.wav', 10, [
    (start: 0.6, end: 4.2),
    (start: 5.0, end: 9.2),
  ], 106);

  final flight = _flightImage();
  final receipt = _receiptImage();
  final trail = _trailImage();
  final site = _siteImage();
  final flyer = _flyerImage();
  media.addAll([flight.media, receipt.media, trail.media, site.media, flyer.media]);

  final cards = <MemoryCard>[];
  MemoryCard add(MemoryCard c) {
    cards.add(c);
    return c;
  }

  Digestion digested(DateTime at) => Digestion(
    status: DigestionStatus.indexed,
    mode: DigestionMode.local,
    updatedAt: at.add(const Duration(seconds: 9)),
  );

  RawInput text(String id, String body, {int order = 0}) =>
      RawInput(id: id, kind: Modality.text, order: order, text: body);

  RawInput audio(String id, _Media m, {int order = 0}) => RawInput(
    id: id,
    kind: Modality.audio,
    order: order,
    mediaId: m.id,
    mime: m.mime,
    durationSec: m.durationSec,
  );

  MemoryCard note(
    String id,
    DateTime at, {
    required String headline,
    required String body,
    required List<String> tags,
    required Vibe vibe,
    List<Vibe> moods = const [],
    List<Entity> entities = const [],
    String? summary,
    String? place,
    WeatherCondition? weather,
    double? temp,
    bool pinned = false,
    DateTime? touched,
    DateTime? expiresAt,
  }) => add(
    MemoryCard(
      id: id,
      createdAt: at,
      lastInteractedAt: touched ?? at,
      isPinned: pinned,
      rawInputs: [text('${id}_text', body)],
      modalities: const [Modality.text],
      digestion: digested(at),
      headline: headline,
      summary: summary,
      contextStamp: _stamp(at, place: place, weather: weather, temp: temp),
      moodProfile: MoodProfile(primaryVibe: vibe, tags: moods),
      topicTags: tags,
      entities: entities,
      expiresAt: expiresAt,
    ),
  );

  MemoryCard voice(
    String id,
    DateTime at, {
    required _Media clip,
    required String headline,
    required String summary,
    required List<TranscriptSegment> transcript,
    required List<String> tags,
    required Vibe vibe,
    List<Entity> entities = const [],
    StructuredTable? table,
    String? place,
    WeatherCondition? weather,
    double? temp,
  }) => add(
    MemoryCard(
      id: id,
      createdAt: at,
      lastInteractedAt: at,
      rawInputs: [audio('${id}_audio', clip)],
      modalities: const [Modality.audio],
      digestion: digested(at),
      headline: headline,
      summary: summary,
      transcriptSegments: transcript,
      structuredTable: table,
      contextStamp: _stamp(at, place: place, weather: weather, temp: temp),
      moodProfile: MoodProfile(primaryVibe: vibe),
      topicTags: tags,
      entities: entities,
    ),
  );

  TranscriptSegment seg(String t, double a, double b) =>
      TranscriptSegment(text: t, startSec: a, endSec: b);

  const marisol = Entity(type: EntityType.person, name: 'Marisol Vega');
  const teo = Entity(type: EntityType.person, name: 'Teo Alvarez');
  const carlos = Entity(type: EntityType.person, name: 'Carlos');

  // ---------------------------------------------------------------- today
  note(
    'card_rain',
    ago(m: 25),
    headline: 'The room after rain',
    body:
        'The whole apartment felt rinsed clean. I opened the window and listened to the '
        'gutters for a while.',
    tags: ['rain', 'apartment', 'quiet'],
    vibe: Vibe.calm,
    place: 'Santo Domingo',
    weather: WeatherCondition.rain,
    temp: 27,
  );
  note(
    'card_begin',
    ago(h: 2, m: 10),
    headline: 'A softer way to begin',
    body: 'Start with one page before opening the day. Keep the first thought unedited.',
    tags: ['morning', 'writing', 'routine'],
    vibe: Vibe.reflective,
    moods: [Vibe.calm],
    place: 'Santo Domingo',
    weather: WeatherCondition.partlyCloudy,
    temp: 29,
  );
  voice(
    'card_walk',
    ago(h: 3, m: 42),
    clip: walk,
    headline: 'Walk home by the river',
    summary: 'A short recording from the walk home, with the last light between the trees.',
    transcript: [
      seg('Walking home along the river.', 0.6, 3.4),
      seg('The last light is catching the tops of the trees.', 4.2, 8.0),
      seg('Remind me to ask Marisol about the print fair.', 8.8, 11.6),
    ],
    tags: ['walk', 'river', 'evening'],
    vibe: Vibe.calm,
    entities: [
      marisol,
      const Entity(type: EntityType.place, name: 'the river path'),
    ],
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 28,
  );
  note(
    'card_parking',
    ago(m: 2),
    headline: 'Parking: level 3, row F',
    body: 'Parked on level 3, row F. I only need to remember it for ten minutes.',
    summary: 'A parking spot, kept for ten minutes. It will fade away on its own.',
    tags: ['parking', 'temporary'],
    vibe: Vibe.urgent,
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 29,
    expiresAt: ahead(m: 8),
  );
  note(
    'card_mockups',
    ago(h: 5, m: 5),
    headline: 'Review Marisol\'s mockups',
    body:
        'Marisol sent the revised mockups. Review the checkout flow by tomorrow evening '
        'and send her comments.',
    tags: ['work', 'design', 'deadline'],
    vibe: Vibe.urgent,
    moods: [Vibe.stressed],
    entities: [marisol],
    place: 'Santo Domingo',
    weather: WeatherCondition.cloudy,
    temp: 28,
  );

  // ---------------------------------------------------------------- 3 days ago
  note(
    'card_cup',
    ago(d: 3, h: 9),
    headline: 'The blue cup',
    body: 'Found it on the back shelf, still carrying the quiet warmth of breakfast.',
    tags: ['home', 'kitchen', 'quiet'],
    vibe: Vibe.calm,
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 30,
  );
  add(
    MemoryCard(
      id: 'card_link_sleep',
      createdAt: ago(d: 3, h: 6),
      lastInteractedAt: ago(d: 3, h: 6),
      rawInputs: const [
        RawInput(
          id: 'card_link_sleep_url',
          kind: Modality.url,
          order: 0,
          sourceUrl: 'https://slowreader.example/the-case-for-boring-mornings',
        ),
      ],
      modalities: const [Modality.url],
      digestion: digested(ago(d: 3, h: 6)),
      headline: 'The case for boring mornings',
      summary: 'An essay arguing that a predictable first hour protects attention all day.',
      linkArchives: const [
        LinkArchive(
          url: 'https://slowreader.example/the-case-for-boring-mornings',
          title: 'The case for boring mornings',
          snapshotText:
              'Most advice about mornings is about doing more. This essay argues for doing '
              'less, in the same order, every day. A boring first hour leaves attention '
              'fresh for what matters. Keep the phone out of reach, write one page by hand, '
              'and let the day start slowly.',
          bullets: [
            'Do the same few things in the same order each morning',
            'Keep the phone out of reach for the first hour',
            'One handwritten page beats any app',
          ],
        ),
      ],
      contextStamp: _stamp(ago(d: 3, h: 6), place: 'Santo Domingo'),
      moodProfile: const MoodProfile(primaryVibe: Vibe.curious),
      topicTags: const ['morning', 'attention', 'routine'],
    ),
  );
  add(
    MemoryCard(
      id: 'card_flight',
      createdAt: ago(d: 3, h: 3),
      lastInteractedAt: ago(d: 3, h: 3),
      rawInputs: [
        RawInput(
          id: 'card_flight_img',
          kind: Modality.image,
          order: 0,
          mediaId: flight.media.id,
          mime: 'image/png',
          fileName: 'boarding-pass.png',
        ),
      ],
      modalities: const [Modality.image],
      digestion: digested(ago(d: 3, h: 3)),
      headline: 'Boarding pass to Lisbon',
      summary: 'Flight VQ 218 leaves early on Saturday: gate 14, boarding at 6:15.',
      ocrText:
          'BOARDING PASS Flight VQ 218 Santo Domingo to Lisbon Gate 14 Boarding 06:15 '
          'Departs 06:45 Seat 22C Passenger T. Alvarez',
      visualDescription:
          'A boarding pass: a navy background with a white ticket card, a teal header band '
          'and a dark barcode block.',
      visualMetadata: _visual(flight.raster, const ['boarding pass', 'ticket', 'barcode']),
      contextStamp: _stamp(ago(d: 3, h: 3), place: 'Santo Domingo'),
      moodProfile: const MoodProfile(primaryVibe: Vibe.excited),
      topicTags: const ['travel', 'flight', 'lisbon'],
      entities: const [
        Entity(type: EntityType.place, name: 'Lisbon'),
        Entity(type: EntityType.other, name: 'Flight VQ 218'),
      ],
    ),
  );
  voice(
    'card_standup',
    ago(d: 3, h: 4),
    clip: standup,
    headline: 'Standup notes',
    summary: 'Marisol is waiting on the icon set, the expense report is due Wednesday.',
    transcript: [
      seg('Marisol is blocked on the icon set until Thursday.', 0.8, 5.6),
      seg('I need to submit the expense report by Wednesday.', 6.6, 11.4),
      seg('Teo offered to pair with me on the search screen.', 12.4, 17.0),
    ],
    tags: ['work', 'standup', 'deadline'],
    vibe: Vibe.curious,
    entities: [marisol, teo],
    place: 'Santo Domingo',
    weather: WeatherCondition.cloudy,
    temp: 28,
  );
  voice(
    'card_apartments',
    ago(d: 3, h: 7),
    clip: apartments,
    headline: 'Three apartments compared',
    summary: 'A spoken comparison of rent, light and commute for three places.',
    transcript: [
      seg('Lantern Row is the cheapest and gets morning light.', 0.6, 4.2),
      seg('Calle Luna costs more but I could walk to work.', 4.8, 8.4),
      seg('Mercado Alto is dark and far away.', 9.0, 11.6),
    ],
    table: const StructuredTable(
      headers: ['Place', 'Rent', 'Light', 'Commute'],
      rows: [
        ['Lantern Row', '\$620', 'Morning sun', '25 min'],
        ['Calle Luna', '\$780', 'Bright', 'Walkable'],
        ['Mercado Alto', '\$540', 'Dark', '50 min'],
      ],
    ),
    tags: ['apartments', 'housing', 'comparison'],
    vibe: Vibe.reflective,
    entities: [
      const Entity(type: EntityType.place, name: 'Lantern Row'),
      const Entity(type: EntityType.place, name: 'Calle Luna'),
      const Entity(type: EntityType.place, name: 'Mercado Alto'),
    ],
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 30,
  );

  // Brain Dump: one master recording and three children that point into it.
  add(
    MemoryCard(
      id: 'card_dump',
      createdAt: ago(d: 3, h: 1),
      lastInteractedAt: ago(d: 3, h: 1),
      rawInputs: [audio('card_dump_audio', dump)],
      modalities: const [Modality.audio],
      digestion: digested(ago(d: 3, h: 1)),
      headline: 'Brain dump on the way home',
      summary: 'Three loose thoughts from one recording: the dentist, a gift and a shelf.',
      transcriptSegments: [
        seg('Okay, brain dump. First, call the dentist.', 1.0, 5.5),
        seg('Move the cleaning to the afternoon if they can.', 6.0, 10.8),
        seg('Gift idea for Teo, a field notebook with grid paper.', 12.0, 16.2),
        seg('He mentioned he keeps losing his sketches.', 16.8, 22.0),
        seg('And the hallway shelf needs two new brackets.', 24.0, 28.4),
        seg('Measure before buying anything, last time I guessed.', 29.2, 35.0),
      ],
      contextStamp: _stamp(ago(d: 3, h: 1), place: 'Santo Domingo'),
      moodProfile: const MoodProfile(primaryVibe: Vibe.calm),
      topicTags: const ['brain dump', 'errands'],
    ),
  );
  MemoryCard child(
    String id,
    int index,
    double from,
    double to, {
    required String headline,
    required String summary,
    required List<TranscriptSegment> transcript,
    required List<String> tags,
    List<Entity> entities = const [],
  }) {
    final at = ago(d: 3, h: 1).add(Duration(seconds: 40 + index));
    return add(
      MemoryCard(
        id: id,
        createdAt: at,
        lastInteractedAt: at,
        rawInputs: [audio('${id}_audio', dump)],
        modalities: const [Modality.audio],
        digestion: digested(at),
        headline: headline,
        summary: summary,
        transcriptSegments: transcript,
        contextStamp: _stamp(ago(d: 3, h: 1), place: 'Santo Domingo'),
        moodProfile: const MoodProfile(primaryVibe: Vibe.calm),
        topicTags: tags,
        entities: entities,
        brainDumpParentId: 'card_dump',
        audioSlice: AudioSlice(startSec: from, endSec: to),
      ),
    );
  }

  child(
    'card_dump_dentist',
    1,
    0.9,
    11.4,
    headline: 'Call the dentist',
    summary: 'Call the dentist and move the cleaning to the afternoon.',
    transcript: [
      seg('Okay, brain dump. First, call the dentist.', 1.0, 5.5),
      seg('Move the cleaning to the afternoon if they can.', 6.0, 10.8),
    ],
    tags: ['health', 'errands'],
  );
  child(
    'card_dump_gift',
    2,
    11.8,
    22.4,
    headline: 'A field notebook for Teo',
    summary: 'Gift idea for Teo: a field notebook with grid paper, since he keeps losing sketches.',
    transcript: [
      seg('Gift idea for Teo, a field notebook with grid paper.', 12.0, 16.2),
      seg('He mentioned he keeps losing his sketches.', 16.8, 22.0),
    ],
    tags: ['gift', 'friends'],
    entities: [teo],
  );
  child(
    'card_dump_shelf',
    3,
    23.8,
    35.4,
    headline: 'Hallway shelf brackets',
    summary: 'The hallway shelf needs two new brackets. Measure before buying.',
    transcript: [
      seg('And the hallway shelf needs two new brackets.', 24.0, 28.4),
      seg('Measure before buying anything, last time I guessed.', 29.2, 35.0),
    ],
    tags: ['home', 'repairs'],
  );

  // ---------------------------------------------------------------- 3 weeks ago
  note(
    'card_coffee_old',
    ago(d: 21, h: 3),
    headline: 'No more late coffee',
    body: 'Decided: no more coffee after 3 pm. Sleep has been better all week.',
    tags: ['coffee', 'sleep', 'habits'],
    vibe: Vibe.reflective,
    moods: [Vibe.calm],
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 29,
  );
  note(
    'card_marisol_tip',
    ago(d: 22, h: 5),
    headline: 'A tip for stuck drafts',
    body:
        'Marisol\'s tip for stuck drafts: write the first version badly on purpose, then '
        'fix it in the morning.',
    tags: ['writing', 'advice', 'drafts'],
    vibe: Vibe.inspired,
    entities: [marisol],
    place: 'Santo Domingo',
    weather: WeatherCondition.cloudy,
    temp: 27,
  );
  note(
    'card_goal',
    ago(d: 20, h: 4),
    headline: 'Finish the short story',
    body: 'I want to finish the short story draft before the end of the year.',
    summary: 'A goal: finish the short story draft before the year ends.',
    tags: ['writing', 'goal', 'story'],
    vibe: Vibe.inspired,
    moods: [Vibe.curious],
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 29,
  );
  add(
    MemoryCard(
      id: 'card_link_tomato',
      createdAt: ago(d: 19, h: 8),
      lastInteractedAt: ago(d: 19, h: 8),
      rawInputs: const [
        RawInput(
          id: 'card_link_tomato_url',
          kind: Modality.url,
          order: 0,
          sourceUrl: 'https://kitchenledger.example/slow-roasted-tomatoes',
        ),
      ],
      modalities: const [Modality.url],
      digestion: digested(ago(d: 19, h: 8)),
      headline: 'Slow-roasted tomatoes',
      summary: 'A recipe: roast halved tomatoes for three hours at a low heat.',
      linkArchives: const [
        LinkArchive(
          url: 'https://kitchenledger.example/slow-roasted-tomatoes',
          title: 'Slow-roasted tomatoes',
          snapshotText:
              'Halve ripe tomatoes, lay them cut side up, add salt, thyme and olive oil. '
              'Roast at 120 degrees for three hours until they collapse and darken. They keep '
              'a week in the fridge under oil.',
          bullets: [
            'Roast at 120 degrees for about three hours',
            'Salt, thyme and olive oil are enough',
            'Keeps a week in the fridge under oil',
          ],
        ),
      ],
      contextStamp: _stamp(ago(d: 19, h: 8), place: 'Santo Domingo'),
      moodProfile: const MoodProfile(primaryVibe: Vibe.curious),
      topicTags: const ['recipe', 'cooking', 'tomatoes'],
    ),
  );
  add(
    MemoryCard(
      id: 'card_receipt',
      createdAt: ago(d: 21, h: 9),
      lastInteractedAt: ago(d: 21, h: 9),
      rawInputs: [
        RawInput(
          id: 'card_receipt_img',
          kind: Modality.image,
          order: 0,
          mediaId: receipt.media.id,
          mime: 'image/png',
          fileName: 'framing-receipt.png',
        ),
        const RawInput(
          id: 'card_receipt_text',
          kind: Modality.text,
          order: 1,
          text: 'Pick the frame up by next Sunday',
        ),
      ],
      modalities: const [Modality.image, Modality.text],
      digestion: digested(ago(d: 21, h: 9)),
      headline: 'Framing shop receipt',
      summary: 'An oak frame for the print, ready for pickup by next Sunday.',
      ocrText:
          'Hartwell Framing Frame 40x50 oak \$86.00 Glass \$7.40 Total \$93.40 '
          'Ready in 2 weeks Pickup Sunday',
      visualDescription:
          'A cream paper receipt on a sand background with an amber total bar and rows of '
          'dark text.',
      visualMetadata: _visual(receipt.raster, const ['receipt', 'portrait', 'list']),
      contextStamp: _stamp(ago(d: 21, h: 9), place: 'Santo Domingo'),
      moodProfile: const MoodProfile(primaryVibe: Vibe.calm),
      topicTags: const ['framing', 'receipt', 'errands'],
      entities: const [
        Entity(type: EntityType.organization, name: 'Hartwell Framing'),
        Entity(type: EntityType.price, name: 'Total', value: '\$93.40'),
      ],
    ),
  );
  note(
    'card_rent',
    ago(d: 9, h: 2),
    headline: 'Rent reminder',
    body: 'Rent is due on the first. Transfer it on the 28th so it clears in time.',
    tags: ['rent', 'money', 'deadline'],
    vibe: Vibe.stressed,
    place: 'Santo Domingo',
    weather: WeatherCondition.drizzle,
    temp: 26,
  );

  // ---------------------------------------------------------------- 6 months ago
  note(
    'card_harbor',
    ago(d: 182, h: 6),
    headline: 'The harbor in August',
    body: 'Salt on the railings and a boy selling figs from a blue crate.',
    tags: ['harbor', 'summer', 'memory'],
    vibe: Vibe.calm,
    place: 'Lisbon',
    weather: WeatherCondition.clear,
    temp: 31,
  );
  voice(
    'card_idea',
    ago(d: 185, h: 5),
    clip: oldVoice,
    headline: 'Idea for a quiet app',
    summary: 'An app that asks for one sentence, with no folders and no titles.',
    transcript: [
      seg('What if an app only asked you for one sentence.', 0.6, 4.4),
      seg('No folders, no titles, nothing to organize.', 5.2, 9.0),
      seg('It would just remember, and let old things fade.', 9.8, 13.4),
    ],
    tags: ['idea', 'product', 'memory'],
    vibe: Vibe.inspired,
    place: 'Santo Domingo',
    weather: WeatherCondition.partlyCloudy,
    temp: 29,
  );
  note(
    'card_books',
    ago(d: 178, h: 3),
    headline: 'Books for the winter',
    body:
        'Books for the winter: The Orchard Year, Slow Rivers, and a book of letters '
        'Marisol lent me.',
    tags: ['books', 'reading', 'winter'],
    vibe: Vibe.curious,
    entities: [
      const Entity(type: EntityType.book, name: 'The Orchard Year'),
      const Entity(type: EntityType.book, name: 'Slow Rivers'),
      marisol,
    ],
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 30,
  );
  note(
    'card_print_fair',
    ago(d: 190, h: 4),
    headline: 'Met Marisol at the print fair',
    body:
        'Met Marisol at the print fair. She makes linocut calendars, and we traded a '
        'postcard for a small poster.',
    tags: ['print fair', 'art', 'people'],
    vibe: Vibe.excited,
    entities: [marisol],
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 30,
  );
  add(
    MemoryCard(
      id: 'card_trail',
      createdAt: ago(d: 176, h: 7),
      lastInteractedAt: ago(d: 176, h: 7),
      rawInputs: [
        RawInput(
          id: 'card_trail_img',
          kind: Modality.image,
          order: 0,
          mediaId: trail.media.id,
          mime: 'image/png',
          fileName: 'trail-map.png',
        ),
      ],
      modalities: const [Modality.image],
      digestion: digested(ago(d: 176, h: 7)),
      headline: 'Cascada trail loop',
      summary: 'A 6 km loop with water at the halfway point.',
      ocrText: 'Cascada Trail loop 6.2 km Start at the lower gate Water at km 3',
      visualDescription:
          'A trail map: green hills on a sand background, a blue lake and a red route '
          'looping between two markers.',
      visualMetadata: _visual(trail.raster, const ['map', 'trail', 'landscape']),
      contextStamp: _stamp(ago(d: 176, h: 7), place: 'Jarabacoa'),
      moodProfile: const MoodProfile(primaryVibe: Vibe.excited),
      topicTags: const ['hiking', 'trail', 'map'],
      entities: const [Entity(type: EntityType.place, name: 'Cascada Trail')],
    ),
  );
  add(
    MemoryCard(
      id: 'card_link_clock',
      createdAt: ago(d: 200, h: 2),
      lastInteractedAt: ago(d: 200, h: 2),
      rawInputs: const [
        RawInput(
          id: 'card_link_clock_url',
          kind: Modality.url,
          order: 0,
          sourceUrl: 'https://clockhistory.example/the-postal-clock',
        ),
      ],
      modalities: const [Modality.url],
      digestion: digested(ago(d: 200, h: 2)),
      headline: 'The history of the postal clock',
      summary: 'How a town clock decided when the last letters left for the coast.',
      linkArchives: const [
        LinkArchive(
          url: 'https://clockhistory.example/the-postal-clock',
          title: 'The postal clock',
          snapshotText:
              'Before timetables, one clock in the town square set the hour the mail left. '
              'Clerks wound it by hand each evening, and a missed minute meant letters '
              'waited a day.',
          bullets: [
            'One clock set the departure of the evening mail',
            'It was wound by hand every evening',
            'A missed minute meant a day of waiting',
          ],
        ),
      ],
      contextStamp: _stamp(ago(d: 200, h: 2), place: 'Santo Domingo'),
      moodProfile: const MoodProfile(primaryVibe: Vibe.curious),
      topicTags: const ['history', 'clocks', 'letters'],
    ),
  );

  // ---------------------------------------------------------------- the rest
  note(
    'card_worth',
    ago(d: 100, h: 4),
    headline: 'Worth rereading',
    body: 'A sentence for a hard day: you do not have to finish a thing to have begun it.',
    tags: ['encouragement', 'keep'],
    vibe: Vibe.reflective,
    moods: [Vibe.calm],
    pinned: true,
    touched: ago(d: 30),
    place: 'Santo Domingo',
  );
  note(
    'card_coffee_new',
    ago(d: 2, h: 5),
    headline: 'Evening espresso with Teo',
    body:
        'Evening espresso with Teo was worth it. I think coffee after 3 pm is fine if I keep '
        'it small.',
    tags: ['coffee', 'friends', 'habits'],
    vibe: Vibe.funny,
    moods: [Vibe.calm],
    entities: [teo],
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 28,
  );
  // ---------------------------------------------------------------- the SRS sample queries
  // These seven memories exist so that every sample query of the requirements finds its card
  // (spec 04, task 12.1). The receipt (last Tuesday) and the three restaurant notes (earlier this
  // month) are placed by the calendar on import: see SeedAnchors.
  note(
    'card_gym',
    ago(d: 6, h: 3),
    headline: 'Leg day in the rain',
    body:
        'Notes from the gym: squats felt heavy today and the rain kept the place nearly empty. '
        'Try five sets of five next week.',
    summary: 'Gym notes from a rainy evening: heavy squats, five sets of five next week.',
    tags: ['gym', 'fitness', 'rain'],
    vibe: Vibe.reflective,
    place: 'Gym',
    weather: WeatherCondition.rain,
    temp: 25,
  );
  note(
    'card_pricing',
    ago(d: 12, h: 2),
    headline: 'Pricing models for the quiet app',
    body:
        'Ideas about pricing models for the quiet app: a one-time purchase, a small yearly plan, '
        'or pay what you want. The free version stays fully usable.',
    summary: 'Three pricing models for the quiet app, with a free version that stays usable.',
    tags: ['pricing', 'product', 'ideas'],
    vibe: Vibe.curious,
    place: 'Santo Domingo',
    weather: WeatherCondition.clear,
    temp: 29,
  );
  voice(
    'card_carlos_voice',
    ago(d: 8, h: 4),
    clip: carlosCall,
    headline: 'Carlos and the studio booking',
    summary: 'Carlos can hold the studio until Friday. Ask him about the deposit.',
    transcript: [
      seg('Carlos called about the studio booking.', 0.6, 4.2),
      seg('He can hold the room until Friday, so ask him about the deposit.', 5.0, 9.2),
    ],
    tags: ['studio', 'booking', 'call'],
    vibe: Vibe.calm,
    entities: [carlos],
    place: 'Santo Domingo',
    weather: WeatherCondition.cloudy,
    temp: 28,
  );
  note(
    'card_resto_pilar',
    ago(d: 12, h: 6),
    headline: 'Casa Pilar for the tasting menu',
    body:
        'Restaurant recommendation: Casa Pilar has a tasting menu worth the wait. Book the late '
        'table on a weekday.',
    summary:
        'A restaurant recommendation: the tasting menu at Casa Pilar, late table on a weekday.',
    tags: ['restaurant', 'recommendation', 'dinner'],
    vibe: Vibe.excited,
    entities: const [Entity(type: EntityType.organization, name: 'Casa Pilar')],
    place: 'Santo Domingo',
  );
  note(
    'card_resto_dumpling',
    ago(d: 10, h: 5),
    headline: 'Dumplings by the harbor',
    body:
        'Restaurant recommendation from Carlos: the dumpling place by the harbor. Go before '
        'seven and order the pork and chive.',
    summary: 'A restaurant recommendation from Carlos: dumplings by the harbor, go before seven.',
    tags: ['restaurant', 'recommendation', 'lunch'],
    vibe: Vibe.funny,
    entities: [
      carlos,
      const Entity(type: EntityType.organization, name: 'Harbor Dumpling House'),
    ],
    place: 'Santo Domingo',
  );
  note(
    'card_resto_mill',
    ago(d: 8, h: 7),
    headline: 'The rooftop at the old mill',
    body:
        'Restaurant recommendation: the rooftop restaurant at the old mill. Ask for the corner '
        'table at sunset.',
    summary: 'A restaurant recommendation: the old mill rooftop, corner table at sunset.',
    tags: ['restaurant', 'recommendation', 'sunset'],
    vibe: Vibe.calm,
    entities: const [Entity(type: EntityType.organization, name: 'The Old Mill')],
    place: 'Santo Domingo',
  );
  add(
    MemoryCard(
      id: 'card_site',
      createdAt: ago(d: 15, h: 5),
      lastInteractedAt: ago(d: 15, h: 5),
      rawInputs: [
        RawInput(
          id: 'card_site_img',
          kind: Modality.image,
          order: 0,
          mediaId: site.media.id,
          mime: 'image/png',
          fileName: 'purple-site.png',
        ),
      ],
      modalities: const [Modality.image],
      digestion: digested(ago(d: 15, h: 5)),
      headline: 'The dark purple studio site',
      summary: 'A website with a dark purple page, a violet hero and a pale headline.',
      ocrText: 'Nightfall Studio Design that glows in the dark Book a call Work Journal About',
      visualDescription:
          'A dark purple website: a violet hero band with a pale headline and a light button, and '
          'three dark cards below.',
      visualMetadata: _visual(site.raster, const ['website', 'landing page', 'dark']),
      contextStamp: _stamp(ago(d: 15, h: 5), place: 'Santo Domingo'),
      moodProfile: const MoodProfile(primaryVibe: Vibe.inspired),
      topicTags: const ['website', 'design', 'inspiration'],
      entities: const [Entity(type: EntityType.organization, name: 'Nightfall Studio')],
    ),
  );
  add(
    MemoryCard(
      id: 'card_concert',
      createdAt: ago(d: 1, h: 3),
      lastInteractedAt: ago(d: 1, h: 3),
      rawInputs: [
        RawInput(
          id: 'card_concert_img',
          kind: Modality.image,
          order: 0,
          mediaId: flyer.media.id,
          mime: 'image/png',
          fileName: 'concert-flyer.png',
        ),
      ],
      modalities: const [Modality.image],
      digestion: digested(ago(d: 1, h: 3)),
      headline: 'The Quiet Hours at Lantern Hall',
      summary: 'A concert flyer for The Quiet Hours at Lantern Hall: doors at 7 PM, show at 8 PM.',
      ocrText:
          'Lantern Hall presents The Quiet Hours live Doors 7 PM Show 8 PM Tickets at the door',
      visualDescription:
          'A dark concert poster with a clay-red banner and a cream headline, a large ring in the '
          'middle and three lines of details below.',
      visualMetadata: _visual(flyer.raster, const ['poster', 'flyer', 'dark']),
      contextStamp: _stamp(ago(d: 1, h: 3), place: 'Santo Domingo'),
      moodProfile: const MoodProfile(primaryVibe: Vibe.excited),
      topicTags: const ['concert', 'music', 'flyer'],
      entities: const [
        Entity(type: EntityType.organization, name: 'Lantern Hall'),
        Entity(type: EntityType.organization, name: 'The Quiet Hours'),
      ],
    ),
  );
  // ---------------------------------------------------------------- derived data
  final byId = {for (final c in cards) c.id: c};
  final embedded = [
    for (final c in cards)
      c.copyWith(
        embedding: HashEmbedding.forText(
          [
            c.headline,
            c.summary,
            for (final r in c.rawInputs) r.text,
            for (final s in c.transcriptSegments ?? const <TranscriptSegment>[]) s.text,
            c.ocrText,
            for (final l in c.linkArchives ?? const <LinkArchive>[]) l.snapshotText,
            ...c.topicTags,
          ].whereType<String>().join(' '),
        ),
      ),
  ];

  MemoryThread thread(
    String id,
    String source,
    String target,
    RelationshipType type,
    String why,
    double confidence, {
    ThreadQuotes? quotes,
  }) => MemoryThread(
    id: id,
    sourceCardId: source,
    targetCardId: target,
    relationshipType: type,
    explanation: why,
    confidenceScore: confidence,
    createdAt: byId[source]!.createdAt.add(const Duration(minutes: 3)),
    quotes: quotes,
  );

  final threads = [
    thread(
      'thread_coffee',
      'card_coffee_new',
      'card_coffee_old',
      RelationshipType.contradiction,
      'Three weeks ago you decided to stop coffee after 3 pm. Now you think it is fine.',
      0.88,
      quotes: const ThreadQuotes(
        sourceSpan: 'coffee after 3 pm is fine',
        targetSpan: 'no more coffee after 3 pm',
      ),
    ),
    thread(
      'thread_marisol_design',
      'card_mockups',
      'card_standup',
      RelationshipType.semanticLink,
      'Both are about Marisol\'s design work this week.',
      0.74,
    ),
    thread(
      'thread_mornings',
      'card_begin',
      'card_link_sleep',
      RelationshipType.semanticLink,
      'Both are about starting the day slowly.',
      0.7,
    ),
    thread(
      'thread_drafts',
      'card_goal',
      'card_marisol_tip',
      RelationshipType.semanticLink,
      'Marisol\'s advice on drafts fits the short story goal.',
      0.8,
    ),
    thread(
      'thread_quiet',
      'card_begin',
      'card_idea',
      RelationshipType.semanticLink,
      'Both want a gentler, less organized way to keep things.',
      0.66,
    ),
    thread(
      'thread_blue',
      'card_cup',
      'card_harbor',
      RelationshipType.serendipity,
      'A blue vessel, six months apart: a cup at home and a crate at the harbor.',
      0.55,
    ),
  ];

  ActionItem action(
    String id,
    String source,
    String title,
    String snippet, {
    DateTime? due,
    DueGranularity? granularity,
    ActionStatus status = ActionStatus.open,
    DateTime? completedAt,
    bool isGoal = false,
    List<MicroStep> steps = const [],
  }) => ActionItem(
    id: id,
    sourceCardId: source,
    title: title,
    contextSnippet: snippet,
    dueDate: due,
    dueGranularity: granularity,
    status: status,
    completedAt: completedAt,
    isGoal: isGoal,
    microSteps: steps,
    origin: ActionOrigin.chronomancer,
    createdAt: byId[source]!.createdAt.add(const Duration(minutes: 1)),
    updatedAt: completedAt ?? byId[source]!.createdAt.add(const Duration(minutes: 1)),
  );

  final actions = [
    action(
      'task_mockups',
      'card_mockups',
      'Review the checkout mockups',
      'Review the checkout flow by tomorrow evening and send her comments.',
      due: ahead(d: 1),
      granularity: DueGranularity.time,
    ),
    action(
      'task_expense',
      'card_standup',
      'Submit the expense report',
      'I need to submit the expense report by Wednesday.',
      due: ahead(d: 2),
      granularity: DueGranularity.day,
    ),
    action(
      'task_dentist',
      'card_dump_dentist',
      'Call the dentist',
      'Call the dentist and move the cleaning to the afternoon.',
      due: ahead(d: 1, h: 6),
      granularity: DueGranularity.day,
    ),
    action(
      'task_flight',
      'card_flight',
      'Be at gate 14 for flight VQ 218',
      'Boarding at 6:15, departs 6:45.',
      due: ahead(d: 4, h: 12, m: 45),
      granularity: DueGranularity.time,
    ),
    action(
      'task_rent',
      'card_rent',
      'Transfer the rent',
      'Transfer it on the 28th so it clears in time.',
      due: ahead(d: 5),
      granularity: DueGranularity.day,
    ),
    action(
      'task_frame',
      'card_receipt',
      'Pick up the frame',
      'Pick the frame up by next Sunday.',
      due: ahead(d: 6),
      granularity: DueGranularity.day,
    ),
    action(
      'task_concert',
      'card_concert',
      'Go to The Quiet Hours concert',
      'Doors at 7 PM, show at 8 PM.',
      // Placed by the calendar when the vault is imported (SeedAnchors.guestVaultActions).
      due: ahead(d: 2, h: 2),
      granularity: DueGranularity.time,
    ),
    action(
      'task_gift',
      'card_dump_gift',
      'Buy a field notebook for Teo',
      'Gift idea for Teo: a field notebook with grid paper.',
      status: ActionStatus.completed,
      completedAt: ago(d: 1, h: 3),
    ),
    action(
      'task_story',
      'card_goal',
      'Finish the short story draft',
      'I want to finish the short story draft before the end of the year.',
      due: ahead(d: 37),
      granularity: DueGranularity.day,
      isGoal: true,
      steps: [
        MicroStep(id: 'step_story_1', title: 'Reread the last page you wrote'),
        MicroStep(id: 'step_story_2', title: 'List the three scenes still missing'),
        MicroStep(id: 'step_story_3', title: 'Write two rough sentences of the next scene'),
        MicroStep(id: 'step_story_4', title: 'Name the ending in one line'),
      ],
    ),
  ];

  const marisolCards = [
    'card_walk',
    'card_mockups',
    'card_standup',
    'card_marisol_tip',
    'card_books',
    'card_print_fair',
  ];
  const teoCards = ['card_standup', 'card_dump_gift', 'card_coffee_new'];
  const carlosCards = ['card_carlos_voice', 'card_resto_dumpling'];
  final dossiers = [
    PersonDossier(
      id: 'dossier_marisol',
      name: 'Marisol Vega',
      aliases: const ['Marisol'],
      aggregatedTraits: const [
        DossierTrait(text: 'Makes linocut calendars', sourceCardId: 'card_print_fair'),
        DossierTrait(
          text: 'Advises writing the first draft badly on purpose',
          sourceCardId: 'card_marisol_tip',
        ),
        DossierTrait(text: 'Lends books', sourceCardId: 'card_books'),
        DossierTrait(text: 'Waiting on the icon set until Thursday', sourceCardId: 'card_standup'),
      ],
      mentionedInCardIds: marisolCards,
      openActionItemIds: const ['task_mockups'],
      lastUpdatedAt: byId['card_mockups']!.createdAt,
    ),
    PersonDossier(
      id: 'dossier_teo',
      name: 'Teo Alvarez',
      aliases: const ['Teo'],
      aggregatedTraits: const [
        DossierTrait(text: 'Keeps losing his sketches', sourceCardId: 'card_dump_gift'),
        DossierTrait(text: 'Offered to pair on the search screen', sourceCardId: 'card_standup'),
      ],
      mentionedInCardIds: teoCards,
      openActionItemIds: const [],
      lastUpdatedAt: byId['card_coffee_new']!.createdAt,
    ),
    PersonDossier(
      id: 'dossier_carlos',
      name: 'Carlos',
      aliases: const [],
      aggregatedTraits: const [
        DossierTrait(text: 'Handles the studio booking', sourceCardId: 'card_carlos_voice'),
        DossierTrait(text: 'Recommends the harbor dumplings', sourceCardId: 'card_resto_dumpling'),
      ],
      mentionedInCardIds: carlosCards,
      openActionItemIds: const [],
      lastUpdatedAt: byId['card_resto_dumpling']!.createdAt,
    ),
  ];

  final notifications = [
    NotificationEvent(
      id: 'note_mockups',
      type: NotificationType.deadline,
      title: 'Marisol\'s mockups are due this evening',
      contextLine: 'You wrote: review the checkout flow and send her comments.',
      sourceCardId: 'card_mockups',
      scheduledFor: ahead(h: 20),
      dedupeKey: 'deadline:task_mockups:1',
    ),
    NotificationEvent(
      id: 'note_parking',
      type: NotificationType.expiryWarning,
      title: 'Parking: level 3, row F is about to fade',
      contextLine: 'You asked to keep it for ten minutes.',
      sourceCardId: 'card_parking',
      scheduledFor: ahead(m: 5),
      dedupeKey: 'expiry:card_parking',
    ),
    NotificationEvent(
      id: 'note_harbor',
      type: NotificationType.serendipity,
      title: 'From August: the harbor',
      contextLine: 'A blue crate, a blue cup. Six months apart.',
      sourceCardId: 'card_harbor',
      relatedCardIds: const ['card_cup'],
      scheduledFor: ahead(h: 14),
      dedupeKey: 'serendipity:card_harbor:card_cup',
    ),
  ];

  final snapshot = VaultSnapshot(
    generatedAt: generatedAt,
    seedVersion: seedVersion,
    cards: embedded,
    threads: threads,
    actionItems: actions,
    dossiers: dossiers,
    notifications: notifications,
    media: [
      for (final m in media)
        MediaEntry(
          id: m.id,
          mime: m.mime,
          path: m.file,
          width: m.width,
          height: m.height,
          durationSec: m.durationSec,
        ),
    ],
  );
  return SeedBundle(snapshot, {for (final m in media) m.file: m.bytes});
}
