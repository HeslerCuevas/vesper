import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:vesper_core/vesper_core.dart' show MediaMime;
import 'package:web/web.dart' as web;

import 'capture_services.dart';
import 'web_input_bridge.dart';

/// Paste and drop through DOM listeners on `document`.
///
/// - `paste`: only when the clipboard holds files (a screenshot, a copied image). Text
///   paste is left alone.
/// - `dragover` / `dragleave` / `drop`: only when the drag carries files, so dragging
///   selected text into the field still works.
class DomWebInputBridge implements WebInputBridge {
  final _dragging = ValueNotifier<bool>(false);
  void Function(List<PickedFile> files)? _onFiles;
  JSFunction? _paste;
  JSFunction? _dragOver;
  JSFunction? _dragLeave;
  JSFunction? _drop;

  @override
  ValueListenable<bool> get dragging => _dragging;

  @override
  void attach(void Function(List<PickedFile> files) onFiles) {
    detach();
    _onFiles = onFiles;
    _paste = ((web.ClipboardEvent e) {
      final files = e.clipboardData?.files;
      if (files == null || files.length == 0) return;
      // A pasted file is not text: take it, and keep the browser from also pasting a
      // file name into the field.
      e.preventDefault();
      unawaited(_read(files));
    }).toJS;
    _dragOver = ((web.DragEvent e) {
      if (!_hasFiles(e.dataTransfer)) return;
      e.preventDefault(); // required for the drop event to fire
      _dragging.value = true;
    }).toJS;
    _dragLeave = ((web.DragEvent e) {
      // `relatedTarget` is null when the pointer leaves the window.
      if (e.relatedTarget == null) {
        _dragging.value = false;
      }
    }).toJS;
    _drop = ((web.DragEvent e) {
      _dragging.value = false;
      final transfer = e.dataTransfer;
      if (!_hasFiles(transfer)) return;
      e.preventDefault();
      unawaited(_read(transfer!.files));
    }).toJS;
    web.document
      ..addEventListener('paste', _paste)
      ..addEventListener('dragover', _dragOver)
      ..addEventListener('dragleave', _dragLeave)
      ..addEventListener('drop', _drop);
  }

  @override
  void detach() {
    web.document
      ..removeEventListener('paste', _paste)
      ..removeEventListener('dragover', _dragOver)
      ..removeEventListener('dragleave', _dragLeave)
      ..removeEventListener('drop', _drop);
    _paste = _dragOver = _dragLeave = _drop = null;
    _onFiles = null;
    _dragging.value = false;
  }

  static bool _hasFiles(web.DataTransfer? transfer) {
    if (transfer == null) return false;
    final types = transfer.types.toDart;
    return types.any((t) => t.toDart == 'Files');
  }

  Future<void> _read(web.FileList list) async {
    final out = <PickedFile>[];
    for (var i = 0; i < list.length; i++) {
      final file = list.item(i);
      if (file == null) continue;
      final buffer = await file.arrayBuffer().toDart;
      final bytes = Uint8List.view(buffer.toDart);
      final reported = MediaMime.normalize(file.type);
      out.add(
        PickedFile(
          // Clipboard screenshots arrive as "image.png".
          name: file.name.isEmpty ? 'Pasted image' : file.name,
          bytes: bytes,
          mime: reported.isEmpty ? MediaMime.fromFileName(file.name) : reported,
        ),
      );
    }
    if (out.isNotEmpty) _onFiles?.call(out);
  }
}

WebInputBridge createWebInputBridge() => DomWebInputBridge();
