import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../data/compile/compile_api.dart';
import '../capture/context_stamper.dart' show apiBaseUrlProvider;
import '../stream/card_text.dart';
import '../stream/card_view_model.dart' show cardIndexProvider;
import 'selection_controller.dart';

/// The backend's compile service, or null when the build has none. Tests override it.
final compileApiProvider = Provider<CompileApi?>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return baseUrl.isEmpty ? null : HttpCompileApi(baseUrl: baseUrl);
});

enum CompileStatus { idle, loading, ready, failed }

@immutable
class CompileState {
  const CompileState({
    this.status = CompileStatus.idle,
    this.mode = CompileMode.outline,
    this.request,
    this.markdown,
    this.error,
    this.retryable = true,
  });

  final CompileStatus status;
  final CompileMode mode;

  /// What was sent, which also says which card each `[n]` is.
  final CompileRequest? request;
  final String? markdown;
  final String? error;
  final bool retryable;

  String? cardIdOf(int ref) => request?.idOf(ref);
}

/// Compile (spec 04, task 11.3): the selected memories become an outline, a checklist or an
/// executive summary. One request per press; a failure keeps the selection and offers Retry.
class CompileController extends Notifier<CompileState> {
  int _generation = 0;

  @override
  CompileState build() {
    ref.onDispose(() => _generation++);
    return const CompileState();
  }

  /// Compiles the current selection as [mode].
  Future<void> run(CompileMode mode) async {
    final generation = ++_generation;
    final api = ref.read(compileApiProvider);
    final index = ref.read(cardIndexProvider);
    final picked = [for (final id in ref.read(selectionProvider)) ?index[id]]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (picked.length < minCompileCards) {
      state = CompileState(
        status: CompileStatus.failed,
        mode: mode,
        error: 'Pick at least two memories to compile.',
        retryable: false,
      );
      return;
    }
    final now = clock.now();
    final request = CompileRequest.build(
      mode: mode,
      now: now,
      timezone: SynthesisRequest.zoneName(now.timeZoneOffset),
      utcOffset: now.timeZoneOffset,
      selected: picked,
      titleOf: cardTitle,
    );
    if (api == null) {
      state = CompileState(
        status: CompileStatus.failed,
        mode: mode,
        request: request,
        error: 'Compile needs the Vesper service, which this build does not have.',
        retryable: false,
      );
      return;
    }
    state = CompileState(status: CompileStatus.loading, mode: mode, request: request);
    try {
      final markdown = await api.compile(request);
      if (generation != _generation || !ref.mounted) return;
      state = CompileState(
        status: CompileStatus.ready,
        mode: mode,
        request: request,
        markdown: markdown,
      );
    } on CompileException catch (e) {
      if (generation != _generation || !ref.mounted) return;
      state = CompileState(
        status: CompileStatus.failed,
        mode: mode,
        request: request,
        error: e.message,
        retryable: e.retryable,
      );
    } on Object {
      if (generation != _generation || !ref.mounted) return;
      state = CompileState(
        status: CompileStatus.failed,
        mode: mode,
        request: request,
        error: 'These memories could not be compiled just now.',
      );
    }
  }

  /// Asks again for the same kind of document, on the selection as it is now.
  Future<void> retry() => run(state.mode);

  /// Forgets the last document (the sheet was closed). The selection stays.
  void reset() {
    _generation++;
    state = const CompileState();
  }
}

final compileControllerProvider = NotifierProvider<CompileController, CompileState>(
  CompileController.new,
);
