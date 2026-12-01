import '../db/vesper_database.dart';

/// Keys of the local `settings` table.
abstract final class SettingKeys {
  static const audioOn = 'audio_on';
  static const reducedMotion = 'reduced_motion';
  static const seedVersion = 'seed_version';
  static const welcomeDismissed = 'welcome_dismissed';
  static const captureDraft = 'capture_draft';

  /// The local day ("2026-11-30") the Serendipity pairing was last drawn for (spec 04, task 10).
  static const lastSerendipityDate = 'last_serendipity_date';

  /// When the last Memory Echo digest was made, as a UTC ISO time (spec 05, task 5).
  static const lastEchoRun = 'last_echo_run';
}

/// Small key/value store on the device: toggles, seed version, unsent drafts.
class SettingsRepository {
  SettingsRepository(this._db);

  final VesperDatabase _db;

  Future<String?> get(String key) async =>
      (await (_db.select(_db.settings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> set(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  Future<void> remove(String key) =>
      (_db.delete(_db.settings)..where((s) => s.key.equals(key))).go();

  Future<bool> getBool(String key, {bool defaultValue = false}) async {
    final raw = await get(key);
    return raw == null ? defaultValue : raw == 'true';
  }

  Future<void> setBool(String key, {required bool value}) => set(key, value.toString());

  Future<int?> getInt(String key) async {
    final raw = await get(key);
    return raw == null ? null : int.tryParse(raw);
  }

  Future<void> setInt(String key, int value) => set(key, value.toString());
}
