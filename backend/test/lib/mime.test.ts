import fc from 'fast-check';
import { describe, expect, it } from 'vitest';
import { allowedMimes, normalizeMime, transcribeMediaFormat, uploadPolicy } from '../../src/lib/mime';
import { uploadRequest } from '../../src/contracts/api';

describe('normalizeMime', () => {
  it('strips codecs parameters and lower-cases', () => {
    expect(normalizeMime('audio/webm;codecs=opus')).toBe('audio/webm');
    expect(normalizeMime('Audio/WebM ; codecs="opus"')).toBe('audio/webm');
    expect(normalizeMime('audio/mp4; codecs=mp4a.40.2')).toBe('audio/mp4');
  });

  it('is idempotent and never leaves a parameter behind', () => {
    fc.assert(
      fc.property(fc.string(), (s) => {
        const once = normalizeMime(s);
        expect(normalizeMime(once)).toBe(once);
        expect(once).not.toContain(';');
        expect(once).toBe(once.toLowerCase());
      }),
    );
  });
});

describe('transcribeMediaFormat', () => {
  it('maps the normalized recorder types', () => {
    expect(transcribeMediaFormat('audio/webm')).toBe('webm');
    expect(transcribeMediaFormat('audio/mp4')).toBe('mp4');
    expect(transcribeMediaFormat('audio/m4a')).toBe('mp4');
    expect(transcribeMediaFormat('audio/x-m4a')).toBe('mp4');
  });

  it('accepts a raw recorder type with parameters', () => {
    expect(transcribeMediaFormat('audio/webm;codecs=opus')).toBe('webm');
  });

  it('returns undefined for non-audio and unknown types', () => {
    expect(transcribeMediaFormat('image/png')).toBeUndefined();
    expect(transcribeMediaFormat('audio/aiff')).toBeUndefined();
  });

  it('every allowed audio upload type has a Transcribe format', () => {
    for (const mime of allowedMimes('audio')) expect(transcribeMediaFormat(mime), mime).toBeDefined();
  });
});

describe('uploadPolicy', () => {
  it('allows listed types per kind only', () => {
    expect(uploadPolicy('audio', 'audio/webm')?.ext).toBe('webm');
    expect(uploadPolicy('image', 'image/png')?.ext).toBe('png');
    expect(uploadPolicy('image', 'audio/webm')).toBeUndefined();
    expect(uploadPolicy('file', 'application/x-msdownload')).toBeUndefined();
  });

  it('a mime with parameters is never allowed (callers must normalize first)', () => {
    expect(uploadPolicy('audio', 'audio/webm;codecs=opus')).toBeUndefined();
  });
});

describe('uploadRequest schema', () => {
  it('rejects any mime that carries a parameter or upper case', () => {
    fc.assert(
      fc.property(fc.constantFrom('audio/webm', 'audio/mp4', 'image/png'), fc.string({ minLength: 1 }), (base, tail) => {
        const r = uploadRequest.safeParse({ cardId: 'c1', kind: 'audio', mime: `${base};${tail}`, sizeBytes: 10 });
        expect(r.success).toBe(false);
      }),
    );
    expect(uploadRequest.safeParse({ cardId: 'c1', kind: 'audio', mime: 'Audio/WebM', sizeBytes: 10 }).success).toBe(false);
  });
});
