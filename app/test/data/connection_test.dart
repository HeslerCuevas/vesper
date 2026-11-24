import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vesper/data/db/connection.dart';

void main() {
  test('every drift web implementation maps to a backend', () {
    for (final impl in WasmStorageImplementation.values) {
      expect(() => backendForWasm(impl), returnsNormally, reason: impl.name);
    }
  });

  test('only the in-memory implementation is reported as not persistent', () {
    for (final impl in WasmStorageImplementation.values) {
      final persistent = backendForWasm(impl).isPersistent;
      expect(persistent, impl != WasmStorageImplementation.inMemory, reason: impl.name);
    }
  });

  test('OPFS and IndexedDB variants are told apart', () {
    expect(backendForWasm(WasmStorageImplementation.opfsLocks), StorageBackend.opfs);
    expect(backendForWasm(WasmStorageImplementation.sharedIndexedDb), StorageBackend.indexedDb);
  });
}
