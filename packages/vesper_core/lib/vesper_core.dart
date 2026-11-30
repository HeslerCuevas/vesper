/// Pure Dart domain logic for Vesper.
///
/// No Flutter imports are allowed in this package, so every invariant can be
/// property-tested with `dart test` and reused by the vesper-vault MCP server.
library;

export 'src/actions/reschedule.dart';
export 'src/audio/peak_envelope.dart';
export 'src/color/color_lexicon.dart';
export 'src/color/color_query.dart';
export 'src/color/lab.dart';
export 'src/color/palette_scoring.dart';
export 'src/decay/decay.dart';
export 'src/design/contrast.dart';
export 'src/design/tokens.dart';
export 'src/digest/chronomancer_validation.dart';
export 'src/digest/table_validation.dart';
export 'src/expiry/expiry.dart';
export 'src/graph/contradictions.dart';
export 'src/graph/dossier_builder.dart';
export 'src/graph/serendipity_picker.dart';
export 'src/graph/thread_graph.dart';
export 'src/graph/thread_planner.dart';
export 'src/map/astral_layout.dart';
export 'src/map/spatial_grid.dart';
export 'src/media/media_mime.dart';
export 'src/model/action_item.dart';
export 'src/model/common.dart';
export 'src/model/digest.dart';
export 'src/model/memory_card.dart';
export 'src/model/memory_thread.dart';
export 'src/model/notification_event.dart';
export 'src/model/person_dossier.dart';
export 'src/model/utc_date_time_converter.dart';
export 'src/scribe/char_span.dart';
export 'src/scribe/expiry_intent_detector.dart';
export 'src/scribe/local_heuristics.dart';
export 'src/scribe/scribe.dart';
export 'src/scribe/temporal_resolver.dart';
export 'src/scribe/url_extractor.dart';
export 'src/search/hash_embedding.dart';
export 'src/search/highlight.dart';
export 'src/search/lexicons.dart';
export 'src/search/query_parser.dart';
export 'src/search/query_plan.dart';
export 'src/search/rank_fusion.dart';
export 'src/search/structured_scoring.dart';
export 'src/slicing/brain_dump.dart';
export 'src/slicing/brain_dump_plan.dart';
export 'src/synthesis/compile.dart';
export 'src/synthesis/synthesis.dart';
export 'src/urgency/urgency.dart';
export 'src/vault/seed_anchors.dart';
export 'src/vault/vault_invariants.dart';
export 'src/vault/vault_rebase.dart';
export 'src/vault/vault_snapshot.dart';
export 'src/version.dart';
