import { describe, expect, it } from 'vitest';
import { apiError, uploadResponse } from '../../src/contracts/api';
import { createUploadsHandler, UPLOAD_URL_TTL_SEC } from '../../src/handlers/uploads';
import { guard } from '../../src/lib/http';
import type { PresignPutInput } from '../../src/lib/presign';
import { bodyOf, makeEvent, makeQuota } from '../support/fakes';

function setup(quotaOverrides = {}) {
  const calls: PresignPutInput[] = [];
  const { deps, store } = makeQuota(quotaOverrides);
  const handler = guard(
    createUploadsHandler({
      bucket: 'media-bucket',
      quota: deps,
      newId: () => 'abc123',
      presign: async (input) => {
        calls.push(input);
        return `https://media-bucket.s3.us-east-1.amazonaws.com/${input.key}?X-Amz-Signature=sig`;
      },
    }),
    () => {},
  );
  return { handler, calls, store };
}

const audioBody = { cardId: 'card_1', kind: 'audio', mime: 'audio/webm', sizeBytes: 400_000 };

describe('POST /v1/uploads', () => {
  it('presigns one key, five minutes, with the normalized Content-Type signed', async () => {
    const { handler, calls } = setup();
    const res = await handler(makeEvent({ body: audioBody }));
    expect(res.statusCode).toBe(200);
    const body = uploadResponse.parse(bodyOf(res));
    expect(body.key).toBe('uploads/card_1/abc123.webm');
    expect(body.method).toBe('PUT');
    expect(body.headers).toEqual({ 'Content-Type': 'audio/webm' });
    expect(body.expiresInSec).toBe(UPLOAD_URL_TTL_SEC);
    expect(UPLOAD_URL_TTL_SEC).toBe(300);
    expect(calls).toEqual([
      { bucket: 'media-bucket', key: body.key, contentType: 'audio/webm', contentLength: 400_000, expiresInSec: 300 },
    ]);
  });

  it.each([
    ['audio/webm', 'webm'],
    ['audio/mp4', 'mp4'],
    ['audio/m4a', 'm4a'],
  ])('accepts normalized recorder type %s', async (mime, ext) => {
    const { handler } = setup();
    const res = await handler(makeEvent({ body: { ...audioBody, mime } }));
    expect(res.statusCode).toBe(200);
    expect(uploadResponse.parse(bodyOf(res)).key.endsWith(`.${ext}`)).toBe(true);
  });

  it('rejects a mime that still has ;codecs= with a typed 400', async () => {
    const { handler, calls } = setup();
    const res = await handler(makeEvent({ body: { ...audioBody, mime: 'audio/webm;codecs=opus' } }));
    expect(res.statusCode).toBe(400);
    const err = apiError.parse(bodyOf(res));
    expect(err.code).toBe('invalid_request');
    expect(err.issues?.[0]?.path).toBe('mime');
    expect(calls).toHaveLength(0);
  });

  it('rejects a type that is not on the allowlist for the kind', async () => {
    const { handler } = setup();
    const res = await handler(makeEvent({ body: { ...audioBody, kind: 'image', mime: 'audio/webm' } }));
    expect(res.statusCode).toBe(400);
    expect(apiError.parse(bodyOf(res)).message).toContain('not allowed');
  });

  it('enforces per-kind size caps', async () => {
    const { handler } = setup();
    const res = await handler(
      makeEvent({ body: { cardId: 'c', kind: 'image', mime: 'image/png', sizeBytes: 11 * 1024 * 1024 } }),
    );
    expect(res.statusCode).toBe(400);
    expect(apiError.parse(bodyOf(res)).issues?.[0]?.path).toBe('sizeBytes');
  });

  it('rejects malformed JSON and unknown fields', async () => {
    const { handler } = setup();
    expect((await handler(makeEvent({ rawBody: '{nope' }))).statusCode).toBe(400);
    expect((await handler(makeEvent({ body: { ...audioBody, extra: 1 } }))).statusCode).toBe(400);
    expect((await handler(makeEvent({}))).statusCode).toBe(400);
  });

  it('counts uploads against the daily quota and returns 429 quota_exhausted', async () => {
    const { handler } = setup({ upload: 2 });
    expect((await handler(makeEvent({ body: audioBody }))).statusCode).toBe(200);
    expect((await handler(makeEvent({ body: audioBody }))).statusCode).toBe(200);
    const res = await handler(makeEvent({ body: audioBody }));
    expect(res.statusCode).toBe(429);
    expect(apiError.parse(bodyOf(res)).code).toBe('quota_exhausted');
    expect(res.headers?.['Retry-After']).toBeDefined();
  });
});
