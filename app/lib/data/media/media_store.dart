import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart' show MediaMime;

import '../db/vesper_database.dart';
import 'media_files.dart';

/// A stored original: its id plus what the UI needs without reading the bytes.
typedef MediaRef = ({String id, String mime, int byteLength, String sha256});

class MediaNotFoundError implements Exception {
  MediaNotFoundError(this.id);

  final String id;

  @override
  String toString() => 'MediaNotFoundError: no media "$id"';
}

/// Stores original media unmodified (GR-04): files on mobile, blobs on the web.
/// Identical bytes are stored once (sha256 dedupe), and reads are byte-exact.
class MediaStore {
  MediaStore(this._db, {this._files});

  final VesperDatabase _db;
  final MediaFileBackend? _files;

  /// Ids are derived from content, so the same bytes always get the same id.
  static String idFor(String sha256Hex) => 'm_${sha256Hex.substring(0, 32)}';

  Future<MediaRef> put(
    Uint8List bytes, {
    required String mime,
    int? width,
    int? height,
    double? durationSec,

    /// The EVP peak envelope of a recording, when it is already known (a live recording
    /// downsamples the amplitudes it collected). Stored beside the original, never in it.
    Uint8List? peaks,
  }) async {
    // The stored type never carries ;codecs=... so the upload Content-Type matches.
    final type = MediaMime.normalize(mime);
    final sha = sha256.convert(bytes).toString();
    final id = idFor(sha);
    final existing = await (_db.select(_db.media)..where((m) => m.id.equals(id))).getSingleOrNull();
    if (existing != null) {
      if (peaks != null && existing.peaks == null) await setPeaks(id, peaks);
      return (id: id, mime: existing.mime, byteLength: existing.byteLength, sha256: sha);
    }
    final files = _files;
    final path = files == null ? null : await files.write(id, bytes);
    await _db
        .into(_db.media)
        .insert(
          MediaCompanion.insert(
            id: id,
            mime: type,
            sha256: sha,
            byteLength: bytes.lengthInBytes,
            bytes: Value(files == null ? bytes : null),
            path: Value(path),
            width: Value(width),
            height: Value(height),
            durationSec: Value(durationSec),
            peaks: Value(peaks),
            createdAt: clock.now().toUtc(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return (id: id, mime: type, byteLength: bytes.lengthInBytes, sha256: sha);
  }

  Future<Uint8List> read(String id) async {
    final row = await (_db.select(_db.media)..where((m) => m.id.equals(id))).getSingleOrNull();
    if (row == null) throw MediaNotFoundError(id);
    final bytes = row.bytes;
    if (bytes != null) return bytes;
    final path = row.path;
    final files = _files;
    if (path == null || files == null) throw MediaNotFoundError(id);
    return files.read(path);
  }

  /// What the peak envelope needs to know about [id]: its type, length and stored peaks.
  Future<({String mime, double? durationSec, Uint8List? peaks})?> audioInfo(String id) async {
    final row = await (_db.select(_db.media)..where((m) => m.id.equals(id))).getSingleOrNull();
    return row == null ? null : (mime: row.mime, durationSec: row.durationSec, peaks: row.peaks);
  }

  /// Stores the peak envelope of [id]. Does nothing when the media is gone.
  Future<void> setPeaks(String id, Uint8List peaks) => (_db.update(
    _db.media,
  )..where((m) => m.id.equals(id))).write(MediaCompanion(peaks: Value(peaks)));

  /// Where [id] lives on disk (mobile), or null when it is kept in the database (web).
  Future<String?> localPath(String id) async {
    final row = await (_db.select(_db.media)..where((m) => m.id.equals(id))).getSingleOrNull();
    return row?.path;
  }

  Future<MediaRef?> describe(String id) async {
    final row = await (_db.select(_db.media)..where((m) => m.id.equals(id))).getSingleOrNull();
    return row == null
        ? null
        : (id: row.id, mime: row.mime, byteLength: row.byteLength, sha256: row.sha256);
  }

  /// Deletes media no raw input references any more. Only called after an
  /// expired card is dissolved (the single deletion path, spec 01 Requirement 3.5).
  Future<int> deleteOrphans() async {
    final orphans = await _db
        .customSelect(
          'SELECT id, path FROM media '
          'WHERE id NOT IN (SELECT media_id FROM raw_inputs WHERE media_id IS NOT NULL)',
          readsFrom: {_db.media, _db.rawInputs},
        )
        .get();
    for (final row in orphans) {
      final path = row.readNullable<String>('path');
      final files = _files;
      if (path != null && files != null) await files.delete(path);
      await (_db.delete(_db.media)..where((m) => m.id.equals(row.read<String>('id')))).go();
    }
    return orphans.length;
  }
}
