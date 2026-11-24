import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

typedef RecordingBytes = ({Uint8List bytes, String mime});

Future<String> newRecordingPath() async {
  final dir = await getTemporaryDirectory();
  final stamp = clock.now().microsecondsSinceEpoch;
  return p.join(dir.path, 'vesper_rec_$stamp.m4a');
}

Future<RecordingBytes> readRecording(String path) async {
  final file = File(path);
  final bytes = await file.readAsBytes();
  await discardRecording(path);
  // AAC-LC in an MPEG-4 container. No `;codecs=` parameter: it is the type the upload
  // will be signed with.
  return (bytes: bytes, mime: 'audio/mp4');
}

Future<void> discardRecording(String path) async {
  final file = File(path);
  if (file.existsSync()) await file.delete();
}
