// MIME handling shared by /v1/uploads and the Transcribe integration.
//
// The client normalizes before signing (spec 02 constraint 2): lower-case, no parameters, so
// `audio/webm;codecs=opus` becomes `audio/webm`. The same string is signed into the presigned
// PUT and sent as Content-Type, so they match byte for byte.

export type UploadKind = 'image' | 'file' | 'audio';

/** Lower-cases, trims and strips `;parameters`. Mirrors `MediaMime.normalize` in vesper_core. */
export function normalizeMime(raw: string): string {
  const base = raw.split(';')[0] ?? '';
  return base.trim().toLowerCase();
}

export interface UploadPolicy {
  ext: string;
  maxBytes: number;
}

const MIB = 1024 * 1024;

const IMAGE: Record<string, string> = {
  'image/png': 'png',
  'image/jpeg': 'jpg',
  'image/webp': 'webp',
  'image/gif': 'gif',
};
const FILE: Record<string, string> = {
  'application/pdf': 'pdf',
  'text/plain': 'txt',
  'text/markdown': 'md',
};
const AUDIO: Record<string, string> = {
  'audio/webm': 'webm',
  'audio/mp4': 'mp4',
  'audio/m4a': 'm4a',
  'audio/x-m4a': 'm4a',
  'audio/mpeg': 'mp3',
  'audio/wav': 'wav',
  'audio/x-wav': 'wav',
  'audio/ogg': 'ogg',
};

const POLICY: Record<UploadKind, { types: Record<string, string>; maxBytes: number }> = {
  image: { types: IMAGE, maxBytes: 10 * MIB },
  file: { types: FILE, maxBytes: 20 * MIB },
  audio: { types: AUDIO, maxBytes: 25 * MIB },
};

/** Returns the policy for a kind and a NORMALIZED MIME, or undefined when not allowed. */
export function uploadPolicy(kind: UploadKind, normalizedMime: string): UploadPolicy | undefined {
  const { types, maxBytes } = POLICY[kind];
  const ext = types[normalizedMime];
  return ext === undefined ? undefined : { ext, maxBytes };
}

export function allowedMimes(kind: UploadKind): string[] {
  return Object.keys(POLICY[kind].types);
}

export type TranscribeMediaFormat = 'webm' | 'mp4' | 'mp3' | 'wav' | 'ogg';

/**
 * Transcribe `MediaFormat` for a recorded clip. Accepts raw or normalized input.
 * `audio/webm` -> webm, `audio/mp4` and `audio/m4a` -> mp4.
 */
export function transcribeMediaFormat(mime: string): TranscribeMediaFormat | undefined {
  switch (normalizeMime(mime)) {
    case 'audio/webm':
      return 'webm';
    case 'audio/mp4':
    case 'audio/m4a':
    case 'audio/x-m4a':
      return 'mp4';
    case 'audio/mpeg':
      return 'mp3';
    case 'audio/wav':
    case 'audio/x-wav':
      return 'wav';
    case 'audio/ogg':
      return 'ogg';
    default:
      return undefined;
  }
}

const AUDIO_BY_EXT: Record<string, string> = {
  webm: 'audio/webm',
  mp4: 'audio/mp4',
  m4a: 'audio/m4a',
  mp3: 'audio/mpeg',
  wav: 'audio/wav',
  ogg: 'audio/ogg',
};

/**
 * Audio MIME type from an upload key. /v1/uploads names every object after its normalized MIME
 * (`uploads/<card>/<id>.webm`), so the extension is reliable for keys this API issued.
 */
export function audioMimeFromKey(key: string): string | undefined {
  const ext = key.split('.').pop()?.toLowerCase() ?? '';
  return AUDIO_BY_EXT[ext];
}
