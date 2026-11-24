import { PutObjectCommand, type S3Client } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';

export interface PresignPutInput {
  bucket: string;
  key: string;
  contentType: string;
  contentLength: number;
  expiresInSec: number;
}

export type PresignPut = (input: PresignPutInput) => Promise<string>;

/**
 * One key, one Content-Type and one exact Content-Length are signed into the URL, so the
 * client cannot upload a different type or a larger body than it declared.
 */
export function createPresignPut(client: S3Client): PresignPut {
  return (input) =>
    getSignedUrl(
      client,
      new PutObjectCommand({
        Bucket: input.bucket,
        Key: input.key,
        ContentType: input.contentType,
        ContentLength: input.contentLength,
      }),
      {
        expiresIn: input.expiresInSec,
        signableHeaders: new Set(['content-type', 'content-length']),
      },
    );
}
