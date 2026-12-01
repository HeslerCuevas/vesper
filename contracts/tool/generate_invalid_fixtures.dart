// Regenerates contracts/fixtures/invalid/ from the valid fixtures. Each invalid
// fixture breaks exactly ONE contract rule, named by its file suffix.
//
//   dart contracts/tool/generate_invalid_fixtures.dart   (run from the repo root)
import 'dart:convert';
import 'dart:io';

typedef Json = Map<String, Object?>;
typedef Mutation = void Function(Json doc);

Json _map(Object? v) => v! as Json;
List<Object?> _list(Object? v) => v! as List<Object?>;

final _cases = <String, (String, Mutation)>{
  'memory_card.no_raw_inputs': (
    'memory_card.text_divining',
    (d) => d['rawInputs'] = <Object?>[],
  ),
  'memory_card.bad_digestion_status': (
    'memory_card.text_divining',
    (d) => _map(d['digestion'])['status'] = 'thinking',
  ),
  'memory_card.missing_expires_at': (
    'memory_card.text_divining',
    (d) => d.remove('expiresAt'),
  ),
  'memory_card.extra_property_folder': (
    'memory_card.text_divining',
    (d) => d['folder'] = 'Inbox',
  ),
  'memory_card.text_input_without_text': (
    'memory_card.text_divining',
    (d) => _map(_list(d['rawInputs']).first).remove('text'),
  ),
  'memory_card.audio_without_duration': (
    'memory_card.brain_dump_child',
    (d) => _map(_list(d['rawInputs']).first).remove('durationSec'),
  ),
  'memory_card.negative_segment_time': (
    'memory_card.brain_dump_child',
    (d) => _map(_list(d['transcriptSegments']).first)['startSec'] = -1,
  ),
  'memory_card.table_single_column': (
    'memory_card.brain_dump_child',
    (d) => _map(d['structuredTable'])['headers'] = ['Apartment'],
  ),
  'memory_card.bad_hex_color': (
    'memory_card.combo_indexed',
    (d) => _list(_map(d['visualMetadata'])['hexPalette'])[0] = 'purple',
  ),
  'memory_card.unknown_vibe': (
    'memory_card.combo_indexed',
    (d) => _map(d['moodProfile'])['primaryVibe'] = 'spooky',
  ),
  'memory_card.non_http_url': (
    'memory_card.combo_indexed',
    (d) => _map(_list(d['rawInputs'])[2])['sourceUrl'] = 'file:///etc/passwd',
  ),
  'memory_card.bad_time_of_day': (
    'memory_card.combo_indexed',
    (d) => _map(d['contextStamp'])['timeOfDay'] = '25:61',
  ),
  'memory_thread.contradiction_without_quotes': (
    'memory_thread.contradiction',
    (d) => d.remove('quotes'),
  ),
  'memory_thread.contradiction_low_confidence': (
    'memory_thread.contradiction',
    (d) => d['confidenceScore'] = 0.5,
  ),
  'memory_thread.confidence_above_one': (
    'memory_thread.semantic_link',
    (d) => d['confidenceScore'] = 1.2,
  ),
  'action_item.micro_step_not_ten_minutes': (
    'action_item.goal_with_steps',
    (d) => _map(_list(d['microSteps']).first)['estimatedMinutes'] = 25,
  ),
  'action_item.bad_status': (
    'action_item.goal_with_steps',
    (d) => d['status'] = 'deleted',
  ),
  'person_dossier.single_mention': (
    'person_dossier.carlos',
    (d) => d['mentionedInCardIds'] = ['card_carlos_01'],
  ),
  'notification_event.bad_type': (
    'notification_event.deadline',
    (d) => d['type'] = 'spam',
  ),
  'digest_request.too_many_neighbors': (
    'digest_request.voice_brain_dump',
    (d) =>
        d['neighbors'] = List<Object?>.filled(6, _list(d['neighbors']).first),
  ),
  'digest_request.bad_content_hash': (
    'digest_request.voice_brain_dump',
    (d) => d['contentHash'] = 'not-a-hash',
  ),
  'digest_result.unknown_step_name': (
    'digest_result.partial_done',
    (d) => _map(d['steps'])['ghostwriter'] = 'ok',
  ),
  'digest_result.bad_step_status': (
    'digest_result.partial_done',
    (d) => _map(d['steps'])['seer'] = 'maybe',
  ),
  'upload_request.mime_with_codecs': (
    'upload_request.audio_webm',
    (d) => d['mime'] = 'audio/webm;codecs=opus',
  ),
  'upload_request.oversize': (
    'upload_request.image_png',
    (d) => d['sizeBytes'] = 30000000,
  ),
  'upload_response.http_url': (
    'upload_response.audio_webm',
    (d) => d['url'] = 'http://vesper-media.s3.amazonaws.com/x',
  ),
  'embed_request.whitespace_only': (
    'embed_request.short_text',
    (d) => d['text'] = '   \n\t ',
  ),
  'embed_response.wrong_dims': (
    'embed_response.titan_v2',
    (d) => _map(d['embedding'])['dims'] = 256,
  ),
  'context_request.latitude_out_of_range': (
    'context_request.santo_domingo',
    (d) => d['latitude'] = 91,
  ),
  'context_response.unknown_weather': (
    'context_response.rain',
    (d) => d['weatherCondition'] = 'hail',
  ),
  'digest_accepted.missing_deduplicated': (
    'digest_accepted.queued',
    (d) => d.remove('deduplicated'),
  ),
  'api_error.unknown_code': (
    'api_error.quota_exhausted',
    (d) => d['code'] = 'teapot',
  ),
  'compile_request.one_card': (
    'compile_request.checklist',
    (d) => d['cards'] = [_list(d['cards']).first],
  ),
  'compile_request.twenty_one_cards': (
    'compile_request.checklist',
    (d) => d['cards'] = List<Object?>.generate(
      21,
      (i) => {
        'ref': i + 1,
        'id': 'card_$i',
        'headline': 'Card $i',
        'snippets': <Object?>[],
        'createdAt': '2026-11-20T17:00:00-04:00',
      },
    ),
  ),
  'compile_request.unknown_mode': (
    'compile_request.checklist',
    (d) => d['mode'] = 'essay',
  ),
  'compile_request.ref_out_of_range': (
    'compile_request.checklist',
    (d) => _map(_list(d['cards']).first)['ref'] = 21,
  ),
  'compile_request.oversized_snippet': (
    'compile_request.checklist',
    (d) => _map(_list(d['cards']).first)['snippets'] = ['x' * 401],
  ),
  'compile_response.empty_markdown': (
    'compile_response.checklist',
    (d) => d['markdown'] = '',
  ),
  'compile_response.extra_property': (
    'compile_response.checklist',
    (d) => d['title'] = 'Notes',
  ),
  'microsteps_request.empty_title': (
    'microsteps_request.goal',
    (d) => _map(d['goal'])['title'] = '',
  ),
  'microsteps_request.extra_property': (
    'microsteps_request.goal',
    (d) => d['cards'] = <Object?>[],
  ),
  'microsteps_request.wrong_mode': (
    'microsteps_request.goal',
    (d) => d['mode'] = 'outline',
  ),
  'microsteps_request.oversized_context': (
    'microsteps_request.goal',
    (d) => _map(d['goal'])['contextSnippet'] = 'x' * 401,
  ),
  'microsteps_response.two_steps': (
    'microsteps_response.three_steps',
    (d) => d['steps'] = _list(d['steps']).take(2).toList(),
  ),
  'microsteps_response.six_steps': (
    'microsteps_response.five_steps',
    (d) => d['steps'] = [..._list(d['steps']), _list(d['steps']).first],
  ),
  'microsteps_response.empty_step_title': (
    'microsteps_response.three_steps',
    (d) => _map(_list(d['steps']).first)['title'] = '',
  ),
  'microsteps_response.long_step_title': (
    'microsteps_response.three_steps',
    (d) => _map(_list(d['steps']).first)['title'] = 'x' * 141,
  ),
  'synthesize_request.no_cards': (
    'synthesize_request.apartment_question',
    (d) => d['cards'] = <Object?>[],
  ),
  'synthesize_request.thirteen_cards': (
    'synthesize_request.apartment_question',
    (d) => d['cards'] = List<Object?>.generate(
      13,
      (i) => {
        'ref': i + 1,
        'id': 'card_$i',
        'headline': 'Card $i',
        'snippets': <Object?>[],
        'createdAt': '2026-11-01T10:00:00Z',
      },
    ),
  ),
  'synthesize_request.empty_question': (
    'synthesize_request.apartment_question',
    (d) => d['question'] = '',
  ),
  'synthesize_request.ref_out_of_range': (
    'synthesize_request.apartment_question',
    (d) => _map(_list(d['cards']).first)['ref'] = 13,
  ),
  'synthesize_request.oversized_snippet': (
    'synthesize_request.apartment_question',
    (d) => _map(_list(d['cards']).first)['snippets'] = <Object?>['x' * 401],
  ),
  'synthesize_response.no_bullets': (
    'synthesize_response.two_bullets',
    (d) => d['bullets'] = <Object?>[],
  ),
  'synthesize_response.bullet_without_refs': (
    'synthesize_response.two_bullets',
    (d) => _map(_list(d['bullets']).first)['refs'] = <Object?>[],
  ),
  'synthesize_response.seven_bullets': (
    'synthesize_response.two_bullets',
    (d) => d['bullets'] = List<Object?>.generate(
      7,
      (i) => {
        'text': 'Bullet $i',
        'refs': <Object?>[1],
      },
    ),
  ),
  'insights.wrong_source': (
    'insights.nightly_seance',
    (d) => d['source'] = 'someone-else',
  ),
  'insights.wrong_schema_version': (
    'insights.nightly_seance',
    (d) => d['schemaVersion'] = 2,
  ),
  'insights.missing_vault_version': (
    'insights.nightly_seance',
    (d) => d.remove('vaultVersion'),
  ),
  'insights.carries_cards': (
    'insights.nightly_seance',
    (d) => d['cards'] = <Object?>[],
  ),
  'insights.thread_wrong_type': (
    'insights.nightly_seance',
    (d) => _map(_list(d['threads']).first)['relationshipType'] = 'serendipity',
  ),
  'insights.thread_bad_card_id': (
    'insights.nightly_seance',
    (d) => _map(_list(d['threads']).first)['targetCardId'] = 'not a card id',
  ),
  'insights.thread_with_resolution': (
    'insights.nightly_seance',
    (d) => _map(_list(d['threads']).first)['resolution'] = {
      'state': 'dismissed',
      'at': '2026-12-02T02:30:00Z',
    },
  ),
  'insights.contradiction_low_confidence': (
    'insights.nightly_seance',
    (d) => _map(_list(d['contradictions']).first)['confidenceScore'] = 0.5,
  ),
  'insights.contradiction_without_quotes': (
    'insights.nightly_seance',
    (d) => _map(_list(d['contradictions']).first).remove('quotes'),
  ),
  'insights.contradiction_with_resolution': (
    'insights.nightly_seance',
    (d) => _map(_list(d['contradictions']).first)['resolution'] = {
      'state': 'resolved',
      'at': '2026-12-02T02:30:00Z',
    },
  ),
  'insights.trait_empty_text': (
    'insights.nightly_seance',
    (d) => _map(_list(d['dossierTraits']).first)['text'] = '',
  ),
  'insights.trait_without_source_card': (
    'insights.nightly_seance',
    (d) => _map(_list(d['dossierTraits']).first).remove('sourceCardId'),
  ),
  'insights.serendipity_wrong_type': (
    'insights.nightly_seance',
    (d) => _map(_list(d['serendipity']).first)['relationshipType'] =
        'semantic_link',
  ),
  'insights.echo_without_cards': (
    'insights.nightly_seance',
    (d) => _map(_list(d['echoes']).first)['cardIds'] = <Object?>[],
  ),
  'insights.echo_duplicate_cards': (
    'insights.nightly_seance',
    (d) => _map(_list(d['echoes']).first)['cardIds'] = ['card_a', 'card_a'],
  ),
  'vault_snapshot.wrong_schema_version': (
    'vault_snapshot.minimal',
    (d) => d['schemaVersion'] = 2,
  ),
  'vault_snapshot.invalid_nested_card': (
    'vault_snapshot.minimal',
    (d) => _map(_list(d['cards']).first)['isPinned'] = 'yes',
  ),
};

void main() {
  final out = Directory('contracts/fixtures/invalid');
  if (out.existsSync()) out.deleteSync(recursive: true);
  out.createSync(recursive: true);
  const encoder = JsonEncoder.withIndent('  ');
  for (final MapEntry(key: name, value: (source, mutate)) in _cases.entries) {
    final raw = File('contracts/fixtures/valid/$source.json')
        .readAsStringSync();
    final doc = jsonDecode(raw) as Json;
    mutate(doc);
    File('${out.path}/$name.json')
        .writeAsStringSync('${encoder.convert(doc)}\n');
  }
  stdout.writeln('wrote ${_cases.length} invalid fixtures');
}
