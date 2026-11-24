import 'dart:typed_data';

/// What a finished recording file contained.
typedef RecordingBytes = ({Uint8List bytes, String mime});

/// A place for the recorder to write. Platform specific (see the `_io` and `_web` files).
Future<String> newRecordingPath() => throw UnsupportedError('No recording storage here');

/// Reads the finished recording and removes the temporary file.
Future<RecordingBytes> readRecording(String path) =>
    throw UnsupportedError('No recording storage here');

/// Removes a recording that was cancelled.
Future<void> discardRecording(String path) async {}
