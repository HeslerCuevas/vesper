import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vesper_core/vesper_core.dart';

import '../data/cards/card_repository.dart';
import '../data/db/vesper_database.dart';
import '../data/media/media_files.dart';
import '../data/media/media_store.dart';
import '../data/seed/seed_importer.dart';
import '../data/settings/settings_repository.dart';

// ---------------------------------------------------------------- data layer

/// The open vault. Overridden at startup (and in tests) with a real database.
final databaseProvider = Provider<VesperDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

/// The filesystem backend for originals on mobile; `null` on the web.
final mediaFilesProvider = Provider<MediaFileBackend?>((ref) => null);

final mediaStoreProvider = Provider<MediaStore>(
  (ref) => MediaStore(ref.watch(databaseProvider), files: ref.watch(mediaFilesProvider)),
);

final cardRepositoryProvider = Provider<CardRepository>(
  (ref) => CardRepository(ref.watch(databaseProvider), ref.watch(mediaStoreProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

/// Every card, newest first, re-emitted on change.
final allCardsProvider = StreamProvider<List<MemoryCard>>(
  (ref) => ref.watch(cardRepositoryProvider).watchAll(),
);

// ---------------------------------------------------------------- settings

/// The bundled Guest Vault importer (first run and "Reset Guest Vault").
final seedImporterProvider = Provider<SeedImporter>(
  (ref) => SeedImporter(
    db: ref.watch(databaseProvider),
    cards: ref.watch(cardRepositoryProvider),
    media: ref.watch(mediaStoreProvider),
    settings: ref.watch(settingsRepositoryProvider),
    loadJson: () => rootBundle.loadString('assets/seed/guest_vault.json'),
    loadMedia: (path) async => (await rootBundle.load('assets/seed/$path')).buffer.asUint8List(),
  ),
);

/// User toggles that survive restarts. Sound and reduced motion default to off: sound is
/// muted until the user unmutes it (REQ-POL-01), and motion follows the platform until
/// overridden.
///
/// [welcomeDismissed] defaults to true so that a state nobody loaded (a widget test, a
/// preview) shows no first-run strip. [loadSettings] reads the stored value, which is false on
/// a fresh install until the user dismisses the strip (spec 06, Requirement 4.3).
@immutable
class SettingsState {
  const SettingsState({
    this.audioOn = false,
    this.reducedMotion = false,
    this.welcomeDismissed = true,
  });

  final bool audioOn;
  final bool reducedMotion;
  final bool welcomeDismissed;

  SettingsState copyWith({bool? audioOn, bool? reducedMotion, bool? welcomeDismissed}) =>
      SettingsState(
        audioOn: audioOn ?? this.audioOn,
        reducedMotion: reducedMotion ?? this.reducedMotion,
        welcomeDismissed: welcomeDismissed ?? this.welcomeDismissed,
      );

  @override
  bool operator ==(Object other) =>
      other is SettingsState &&
      other.audioOn == audioOn &&
      other.reducedMotion == reducedMotion &&
      other.welcomeDismissed == welcomeDismissed;

  @override
  int get hashCode => Object.hash(audioOn, reducedMotion, welcomeDismissed);
}

/// Settings loaded before the first frame (overridden in `main` and in tests).
final initialSettingsProvider = Provider<SettingsState>((ref) => const SettingsState());

class SettingsController extends Notifier<SettingsState> {
  @override
  SettingsState build() => ref.watch(initialSettingsProvider);

  Future<void> setAudioOn({required bool value}) async {
    state = state.copyWith(audioOn: value);
    await ref.read(settingsRepositoryProvider).setBool(SettingKeys.audioOn, value: value);
  }

  Future<void> setReducedMotion({required bool value}) async {
    state = state.copyWith(reducedMotion: value);
    await ref.read(settingsRepositoryProvider).setBool(SettingKeys.reducedMotion, value: value);
  }

  /// Closes the first-run strip for good. The choice is stored on this device.
  Future<void> dismissWelcome() async {
    if (state.welcomeDismissed) return;
    state = state.copyWith(welcomeDismissed: true);
    await ref.read(settingsRepositoryProvider).setBool(SettingKeys.welcomeDismissed, value: true);
  }
}

final settingsProvider = NotifierProvider<SettingsController, SettingsState>(
  SettingsController.new,
);

/// Loads the persisted toggles. Call once at startup, before `runApp`.
Future<SettingsState> loadSettings(SettingsRepository repo) async => SettingsState(
  audioOn: await repo.getBool(SettingKeys.audioOn),
  reducedMotion: await repo.getBool(SettingKeys.reducedMotion),
  welcomeDismissed: await repo.getBool(SettingKeys.welcomeDismissed),
);

// ---------------------------------------------------------------- time

/// "Now", refreshed every 30 seconds, so day groups and relative labels roll over
/// without a rebuild storm. Reads the injectable `clock`.
class NowController extends Notifier<DateTime> {
  @override
  DateTime build() {
    final timer = Timer.periodic(const Duration(seconds: 30), (_) => state = clock.now());
    ref.onDispose(timer.cancel);
    return clock.now();
  }
}

final nowProvider = NotifierProvider<NowController, DateTime>(NowController.new);

// ---------------------------------------------------------------- selection

/// The card shown in the detail drawer (expanded and large layouts).
class SelectedCardController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

final selectedCardIdProvider = NotifierProvider<SelectedCardController, String?>(
  SelectedCardController.new,
);

// ---------------------------------------------------------------- focus targets

/// Focus node of the search field, so `/` can jump to it from anywhere.
final searchFocusNodeProvider = Provider<FocusNode>((ref) {
  final node = FocusNode(debugLabel: 'search');
  ref.onDispose(node.dispose);
  return node;
});

/// Focus node of the capture field, so `N` can jump to it from anywhere.
final captureFocusNodeProvider = Provider<FocusNode>((ref) {
  final node = FocusNode(debugLabel: 'capture');
  ref.onDispose(node.dispose);
  return node;
});
