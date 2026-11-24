// Per-IP daily quota (spec 02 task 4.4). The IP is hashed with a secret salt and never stored.
// One DynamoDB item per hashed IP per UTC day holds one atomic counter per quota kind.
import { createHash } from 'node:crypto';
import { SSMClient, GetParameterCommand } from '@aws-sdk/client-ssm';
import { ConditionalCheckFailedException } from '@aws-sdk/client-dynamodb';
import { UpdateCommand, type DynamoDBDocumentClient } from '@aws-sdk/lib-dynamodb';
import { clientIp, ApiException, type Handler, type HttpEvent } from './http';
import type { QuotaKind } from './config';

export interface QuotaStore {
  /** Atomically increments the counter unless it already reached `limit`. */
  consume(pk: string, kind: QuotaKind, limit: number, expiresAtEpochSec: number): Promise<boolean>;
}

export function dayKey(now: Date): string {
  return now.toISOString().slice(0, 10).replaceAll('-', '');
}

export function secondsUntilNextUtcMidnight(now: Date): number {
  const next = Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1);
  return Math.max(1, Math.ceil((next - now.getTime()) / 1000));
}

/** sha256(salt:ip), truncated to 32 hex chars (128 bits): plenty for a counter key. */
export function hashIp(ip: string, salt: string): string {
  return createHash('sha256').update(`${salt}:${ip}`).digest('hex').slice(0, 32);
}

export function quotaKey(ipHash: string, now: Date): string {
  return `quota#${ipHash}#${dayKey(now)}`;
}

export class DynamoQuotaStore implements QuotaStore {
  constructor(
    private readonly doc: DynamoDBDocumentClient,
    private readonly table: string,
  ) {}

  async consume(pk: string, kind: QuotaKind, limit: number, expiresAtEpochSec: number): Promise<boolean> {
    try {
      await this.doc.send(
        new UpdateCommand({
          TableName: this.table,
          Key: { pk },
          UpdateExpression: 'SET #ttl = if_not_exists(#ttl, :ttl) ADD #kind :one',
          ConditionExpression: 'attribute_not_exists(#kind) OR #kind < :limit',
          ExpressionAttributeNames: { '#kind': kind, '#ttl': 'ttl' },
          ExpressionAttributeValues: { ':one': 1, ':limit': limit, ':ttl': expiresAtEpochSec },
        }),
      );
      return true;
    } catch (err) {
      if (err instanceof ConditionalCheckFailedException) return false;
      throw err;
    }
  }
}

/** Resolves the salt once per container: SSM SecureString first, then the stack fallback. */
export function createSaltProvider(opts: {
  ssm: Pick<SSMClient, 'send'>;
  paramName: string;
  fallback: string;
}): () => Promise<string> {
  let cached: Promise<string> | undefined;
  return () => {
    cached ??= opts.ssm
      .send(new GetParameterCommand({ Name: opts.paramName, WithDecryption: true }))
      .then((r) => r.Parameter?.Value || opts.fallback)
      .catch(() => opts.fallback);
    return cached;
  };
}

export interface QuotaDeps {
  store: QuotaStore;
  salt: () => Promise<string>;
  limits: Record<QuotaKind, number>;
  now?: () => Date;
}

/** Throws `429 quota_exhausted` when the caller has used up today's allowance for `kind`. */
export async function enforceQuota(deps: QuotaDeps, event: HttpEvent, kind: QuotaKind): Promise<void> {
  const now = (deps.now ?? (() => new Date()))();
  const ipHash = hashIp(clientIp(event), await deps.salt());
  const ttl = Math.floor(now.getTime() / 1000) + 48 * 3600;
  const allowed = await deps.store.consume(quotaKey(ipHash, now), kind, deps.limits[kind], ttl);
  if (!allowed) {
    throw new ApiException('quota_exhausted', 'Daily AI quota reached for this address.', {
      retryAfterSec: secondsUntilNextUtcMidnight(now),
    });
  }
}

/** Middleware: counts one unit of `kind` before running the handler. */
export function withQuota(deps: QuotaDeps, kind: QuotaKind, inner: Handler): Handler {
  return async (event) => {
    await enforceQuota(deps, event, kind);
    return inner(event);
  };
}
