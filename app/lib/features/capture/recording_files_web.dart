import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:vesper_core/vesper_core.dart' show MediaMime;

typedef RecordingBytes = ({Uint8List bytes, String mime});

/// The browser keeps the recording in memory and hands back a `blob:` URL, so there is
/// no path to choose.
Future<String> newRecordingPath() async => '';

Future<RecordingBytes> readRecording(String path) async {
  final response = await http.get(Uri.parse(path));
  // MediaRecorder reports `audio/webm;codecs=opus`. Strip the parameter here so the
  // value stored on the card, signed into the upload and sent as `Content-Type` match.
  final reported = response.headers['content-type'] ?? 'audio/webm';
  final mime = MediaMime.normalize(reported);
  return (bytes: response.bodyBytes, mime: MediaMime.isAudio(mime) ? mime : 'audio/webm');
}

Future<void> discardRecording(String path) async {}
