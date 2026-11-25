import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:vesper_core/vesper_core.dart';

import '../media/media_store.dart';

/// One file the user attached before sending: already stored unmodified in the
/// [MediaStore] (GR-04), so a reload keeps it.
class CaptureAttachment {
  const CaptureAttachment({
    required this.media,
    required this.fileName,
    required this.kind,
    this.durationSec,
  });

  /// The stored original. [MediaRef.mime] is already normalized (no `;codecs=`).
  final MediaRef media;
  final String fileName;

  /// `image`, `audio` or `file`.
  final Modality kind;
  final double? durationSec;

  Map<String, Object?> toJson() => {
    'id': media.id,
    'mime': media.mime,
    'byteLength': media.byteLength,
    'sha256': media.sha256,
    'fileName': fileName,
    'kind': kind.name,
    'durationSec': durationSec,
  };

  static CaptureAttachment? fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final mime = json['mime'];
    final length = json['byteLength'];
    final sha = json['sha256'];
    final name = json['fileName'];
    final kind = Modality.values.where((m) => m.name == json['kind']).firstOrNull;
    if (id is! String ||
        mime is! String ||
        length is! int ||
        sha is! String ||
        name is! String ||
        kind == null) {
      return null;
    }
    final duration = json['durationSec'];
    return CaptureAttachment(
      media: (id: id, mime: mime, byteLength: length, sha256: sha),
      fileName: name,
      kind: kind,
      durationSec: duration is num ? duration.toDouble() : null,
    );
  }
}

/// What the capture bar hands to the repository on send: any mix of text, links,
/// images, files and one voice clip, with no required field (GR-01).
class CaptureDraft {
  const CaptureDraft({this.text = '', this.attachments = const [], this.brainDump = false});

  final String text;
  final List<CaptureAttachment> attachments;

  /// True when the voice clip is a Brain Dump: a long ramble the crew splits into one
  /// child card per topic (spec 02 task 8.2).
  final bool brainDump;

  bool get isEmpty => text.trim().isEmpty && attachments.isEmpty;
}

/// Card and job ids: sortable by time, unique enough for one device.
abstract final class CaptureIds {
  static final _random = math.Random.secure();

  static String newCardId([DateTime? now]) {
    final micros = (now ?? clock.now()).toUtc().microsecondsSinceEpoch;
    return 'c_${micros.toRadixString(36)}${_suffix()}';
  }

  static String _suffix() => List.generate(5, (_) => _random.nextInt(36).toRadixString(36)).join();
}
