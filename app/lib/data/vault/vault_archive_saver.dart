import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'vault_archive_saver_io.dart'
    if (dart.library.js_interop) 'vault_archive_saver_web.dart'
    as platform;

/// Saves the vault archive (spec 06, task 3.2): a download in the browser (a blob and a link,
/// through `package:web`), the system save sheet on phones, which also offers the share
/// targets. Behind an interface so tests need no browser and no file dialog.
abstract class VaultArchiveSaver {
  /// Saves [bytes] as [fileName]. False when the person cancelled.
  Future<bool> save({required String fileName, required Uint8List bytes});
}

class SystemVaultArchiveSaver implements VaultArchiveSaver {
  const SystemVaultArchiveSaver();

  @override
  Future<bool> save({required String fileName, required Uint8List bytes}) =>
      platform.saveVaultArchive(fileName, bytes);
}

final vaultArchiveSaverProvider = Provider<VaultArchiveSaver>(
  (ref) => const SystemVaultArchiveSaver(),
);
