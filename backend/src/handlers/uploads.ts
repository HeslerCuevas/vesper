// POST /v1/uploads -> one presigned PUT (single key, 5 minutes, signed Content-Type and size).
import { randomUUID } from 'node:crypto';
import { uploadRequest, type UploadResponse } from '../contracts/api';
import { ApiException, guard, json, parseBody, type Handler } from '../lib/http';
import { allowedMimes, normalizeMime, uploadPolicy } from '../lib/mime';
import { enforceQuota, type QuotaDeps } from '../lib/quota';
import { createPresignPut, type PresignPut } from '../lib/presign';
import { config as getConfig, quotaDeps, s3 } from '../lib/aws';
import { requireConfig } from '../lib/config';

export const UPLOAD_URL_TTL_SEC = 300;

export interface UploadsDeps {
  bucket: string;
  presign: PresignPut;
  quota: QuotaDeps;
  newId?: () => string;
}

export function createUploadsHandler(deps: UploadsDeps): Handler {
  const newId = deps.newId ?? (() => randomUUID().replaceAll('-', ''));
  return async (event) => {
    const body = parseBody(event, uploadRequest);

    // The schema already rejects ';codecs=...' and upper case, so this is normally a no-op.
    const mime = normalizeMime(body.mime);
    const policy = uploadPolicy(body.kind, mime);
    if (!policy) {
      throw new ApiException('invalid_request', `MIME type ${mime} is not allowed for ${body.kind} uploads.`, {
        issues: [{ path: 'mime', message: `allowed: ${allowedMimes(body.kind).join(', ')}` }],
      });
    }
    if (body.sizeBytes > policy.maxBytes) {
      throw new ApiException('invalid_request', `A ${body.kind} upload may be at most ${policy.maxBytes} bytes.`, {
        issues: [{ path: 'sizeBytes', message: `must be <= ${policy.maxBytes}` }],
      });
    }

    await enforceQuota(deps.quota, event, 'upload');

    const key = `uploads/${body.cardId}/${newId()}.${policy.ext}`;
    const url = await deps.presign({
      bucket: deps.bucket,
      key,
      contentType: mime,
      contentLength: body.sizeBytes,
      expiresInSec: UPLOAD_URL_TTL_SEC,
    });
    const response: UploadResponse = {
      key,
      url,
      method: 'PUT',
      headers: { 'Content-Type': mime },
      expiresInSec: UPLOAD_URL_TTL_SEC,
      maxBytes: policy.maxBytes,
    };
    return json(200, response);
  };
}

let cached: Handler | undefined;
export const handler: Handler = guard((event) => {
  if (!cached) {
    const c = getConfig();
    requireConfig(c, 'mediaBucket', 'jobsTable');
    cached = createUploadsHandler({ bucket: c.mediaBucket, presign: createPresignPut(s3()), quota: quotaDeps() });
  }
  return cached(event);
});
