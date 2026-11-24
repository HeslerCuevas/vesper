import '../db/vesper_database.dart';

/// Keys of the local `settings` table.
abstract final class SettingKeys {
  static const audioOn = 'audio_on';
  static const reducedMotion = 'reduced_motion';
  static const seedVersion = 'seed_version';
  static const welcomeDismissed = 'welcome_dismissed';
  static const captureDraft = 'capture_draft';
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
