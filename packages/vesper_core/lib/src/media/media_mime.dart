/// MIME handling for captured media (spec 02, audio normalization).
///
/// Browsers report recordings as `audio/webm;codecs=opus`. S3 presigned PUTs sign the
/// `Content-Type` header, so the type stored on the card, the one signed by the
/// backend and the one sent by the uploader must match byte for byte. Every layer
/// therefore uses [normalize] and never the raw recorder string.
abstract final class MediaMime {
  /// Lower-cases [mime], drops parameters (`;codecs=opus`, `;charset=...`) and trims
  /// whitespace: `Audio/WebM; codecs=opus` becomes `audio/webm`. Idempotent.
  static String normalize(String mime) {
    final end = mime.indexOf(';');
    return (end < 0 ? mime : mime.substring(0, end)).trim().toLowerCase();
  }

  static bool isAudio(String mime) => normalize(mime).startsWith('audio/');
  static bool isImage(String mime) => normalize(mime).startsWith('image/');
  static bool isPdf(String mime) => normalize(mime) == 'application/pdf';

  /// The AWS Transcribe `MediaFormat` for an audio [mime], or null when Transcribe
  /// cannot take it. `audio/mp4` and `audio/m4a` both map to `mp4`.
  static String? transcribeFormat(String mime) => switch (normalize(mime)) {
    'audio/webm' => 'webm',
    'audio/mp4' || 'audio/m4a' || 'audio/x-m4a' || 'audio/aac' => 'mp4',
    'audio/mpeg' || 'audio/mp3' => 'mp3',
    'audio/wav' || 'audio/x-wav' || 'audio/wave' => 'wav',
    'audio/ogg' => 'ogg',
    'audio/flac' || 'audio/x-flac' => 'flac',
    'audio/amr' => 'amr',
    _ => null,
  };

  /// A file extension for [mime], used for download and upload names.
  static String extensionFor(String mime) => switch (normalize(mime)) {
    'audio/webm' => 'webm',
    'audio/mp4' || 'audio/m4a' || 'audio/x-m4a' || 'audio/aac' => 'm4a',
    'audio/mpeg' || 'audio/mp3' => 'mp3',
    'audio/wav' || 'audio/x-wav' || 'audio/wave' => 'wav',
    'image/png' => 'png',
    'image/jpeg' || 'image/jpg' => 'jpg',
    'image/webp' => 'webp',
    'image/gif' => 'gif',
    'application/pdf' => 'pdf',
    _ => 'bin',
  };

  /// A best-effort type from a file name, for pickers that do not report one.
  static String fromFileName(String name) {
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
    return switch (ext) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'heic' => 'image/heic',
      'pdf' => 'application/pdf',
      'm4a' => 'audio/mp4',
      'mp3' => 'audio/mpeg',
      'wav' => 'audio/wav',
      'webm' => 'audio/webm',
      'ogg' => 'audio/ogg',
      'txt' || 'md' => 'text/plain',
      _ => 'application/octet-stream',
    };
  }
}
