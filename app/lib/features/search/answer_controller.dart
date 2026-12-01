import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../data/search/synthesize_api.dart';
import '../capture/context_stamper.dart' show apiBaseUrlProvider;
import '../stream/card_text.dart';
import '../stream/card_view_model.dart' show cardIndexProvider;
import 'search_controller.dart';

/// The backend's answer service, or null when the build has none. Tests override it.
final synthesizeApiProvider = Provider<SynthesizeApi?>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return baseUrl.isEmpty ? null : HttpSynthesizeApi(baseUrl: baseUrl);
});

enum AnswerStatus {
  /// Nothing to show: not a question, no results, no backend, or the answer failed.
  hidden,

  /// Asked, not answered yet.
  loading,

  /// Bullets are in.
  ready,
}

@immutable
class AnswerState {
  const AnswerState({this.status = AnswerStatus.hidden, this.request, this.bullets = const []});

  final AnswerStatus status;

  /// What was asked, which also says which card each ref is.
  final SynthesisRequest? request;
  final List<AnswerBullet> bullets;

  bool get visible => status != AnswerStatus.hidden;

  /// The card id behind a cited [ref].
  String? cardIdOf(int ref) => request?.idOf(ref);
}

/// A synthesized, cited answer to a question (spec 04, task 5.3).
///
/// When the search settles on a question (it ends with "?", starts with an interrogative or
/// asks for "all", "every" or a "list"), the best twelve results go to `POST /v1/synthesize`.
/// It is single-shot: one question gives one answer, and nothing here takes a follow-up.
/// Any failure hides the card and leaves the results as they are.
class AnswerController extends Notifier<AnswerState> {
  int _generation = 0;
  String? _key;

  // Answers already had this session, by question and results, so going back and forth
  // between searches does not ask (and pay) again.
  final Map<String, List<AnswerBullet>> _memo = {};

  @override
  AnswerState build() {
    ref.onDispose(() => _generation++);
    ref.listen<SearchState>(searchControllerProvider, (_, next) => _onSearch(next));
    // This controller may first be read after a search settled, so look once now (not inside
    // build, which cannot set state).
    scheduleMicrotask(() {
      if (ref.mounted) _onSearch(ref.read(searchControllerProvider));
    });
    return const AnswerState();
  }

  void _hide() {
    _generation++;
    _key = null;
    if (state.status != AnswerStatus.hidden) state = const AnswerState();
  }

  void _onSearch(SearchState search) {
    final api = ref.read(synthesizeApiProvider);
    final eligible =
        api != null &&
        search.active &&
        search.plan.isQuestion &&
        search.results.isNotEmpty &&
        !search.searching &&
        search.semantic != SemanticStatus.pending;
    if (!eligible) {
      // A search still settling keeps the answer it had; anything else removes it.
      if (api == null || !search.active || !search.plan.isQuestion || search.results.isEmpty) {
        _hide();
      }
      return;
    }

    final question = search.plan.original.trim();
    final top = search.results.take(maxSynthesisCards).toList();
    final key = '$question|${top.map((r) => r.cardId).join(',')}';
    if (key == _key) return;
    _key = key;
    final generation = ++_generation;

    final byId = ref.read(cardIndexProvider);
    final cards = [for (final r in top) ?byId[r.cardId]];
    final snippets = {
      for (final r in top)
        if (r.lexical != null && r.lexical!.snippet.text.trim().isNotEmpty)
          r.cardId: r.lexical!.snippet.text.trim(),
    };
    final now = clock.now();
    final request = SynthesisRequest.build(
      question: question,
      now: now,
      timezone: SynthesisRequest.zoneName(now.timeZoneOffset),
      utcOffset: now.timeZoneOffset,
      results: cards,
      titleOf: cardTitle,
      snippetsOf: (card) => [?snippets[card.id]],
    );
    if (request.cards.isEmpty) {
      _hide();
      return;
    }

    final known = _memo[key];
    if (known != null) {
      state = AnswerState(status: AnswerStatus.ready, request: request, bullets: known);
      return;
    }
    state = AnswerState(status: AnswerStatus.loading, request: request);
    unawaited(_ask(api, request, key, generation));
  }

  Future<void> _ask(SynthesizeApi api, SynthesisRequest request, String key, int generation) async {
    try {
      final bullets = await api.synthesize(request);
      // Whatever the API did, only refs of this request may be cited.
      final safe = Citations.validate({
        'bullets': [
          for (final b in bullets) {'text': b.text, 'refs': b.refs},
        ],
      }, sentRefs: request.refs);
      if (!ref.mounted || generation != _generation) return;
      if (safe.isEmpty) {
        _hide();
        return;
      }
      _memo[key] = safe;
      state = AnswerState(status: AnswerStatus.ready, request: request, bullets: safe);
    } on Object {
      if (!ref.mounted || generation != _generation) return;
      _hide();
    }
  }
}

final answerControllerProvider = NotifierProvider<AnswerController, AnswerState>(
  AnswerController.new,
);
