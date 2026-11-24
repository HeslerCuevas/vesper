// Digestion job store (DynamoDB single table, TTL on every item).
//   job#<id>                  the job record
//   idem#<cardId>#<hash>#<steps>  idempotency pointer to a job id
import { ConditionalCheckFailedException } from '@aws-sdk/client-dynamodb';
import { GetCommand, PutCommand, UpdateCommand, type DynamoDBDocumentClient } from '@aws-sdk/lib-dynamodb';
import type { DigestResult, JobStatus, StepStatus } from '../contracts/digest';
import type { DigestStep } from '../contracts/common';

export const JOB_TTL_SEC = 24 * 3600;

export interface JobRecord {
  jobId: string;
  cardId: string;
  status: JobStatus;
  steps: Partial<Record<DigestStep, StepStatus>>;
  /** Partial digest fields accumulated by the Conductor. */
  result: Partial<Omit<DigestResult, 'jobId' | 'cardId' | 'status' | 'steps'>>;
  error?: { code: 'invalid_request' | 'quota_exhausted' | 'upstream_unavailable' | 'internal'; message: string };
  createdAt: string;
  updatedAt: string;
  ttl: number;
}

export type JobPatch = Partial<Pick<JobRecord, 'status' | 'steps' | 'result' | 'error'>>;

export interface JobStore {
  getJob(jobId: string): Promise<JobRecord | undefined>;
  createJob(job: JobRecord): Promise<void>;
  updateJob(jobId: string, patch: JobPatch): Promise<void>;
  getIdempotentJobId(idemKey: string): Promise<string | undefined>;
  /** Points the idempotency key at `jobId` when absent, or when it still points at `replaces`. */
  claimIdempotency(idemKey: string, jobId: string, replaces?: string): Promise<{ claimed: boolean; jobId: string }>;
}

export function idempotencyKey(cardId: string, contentHash: string, steps: readonly string[]): string {
  return `idem#${cardId}#${contentHash}#${[...steps].sort().join('-')}`;
}

export class DynamoJobStore implements JobStore {
  constructor(
    private readonly doc: DynamoDBDocumentClient,
    private readonly table: string,
  ) {}

  async getJob(jobId: string): Promise<JobRecord | undefined> {
    const r = await this.doc.send(new GetCommand({ TableName: this.table, Key: { pk: `job#${jobId}` } }));
    if (!r.Item) return undefined;
    const { pk: _pk, ...rest } = r.Item as { pk: string } & JobRecord;
    return rest;
  }

  async createJob(job: JobRecord): Promise<void> {
    await this.doc.send(
      new PutCommand({
        TableName: this.table,
        Item: { pk: `job#${job.jobId}`, ...job },
        ConditionExpression: 'attribute_not_exists(pk)',
      }),
    );
  }

  async updateJob(jobId: string, patch: JobPatch): Promise<void> {
    const names: Record<string, string> = { '#updatedAt': 'updatedAt' };
    const values: Record<string, unknown> = { ':updatedAt': new Date().toISOString() };
    const sets = ['#updatedAt = :updatedAt'];
    for (const [k, v] of Object.entries(patch)) {
      if (v === undefined) continue;
      names[`#${k}`] = k;
      values[`:${k}`] = v;
      sets.push(`#${k} = :${k}`);
    }
    await this.doc.send(
      new UpdateCommand({
        TableName: this.table,
        Key: { pk: `job#${jobId}` },
        UpdateExpression: `SET ${sets.join(', ')}`,
        ConditionExpression: 'attribute_exists(pk)',
        ExpressionAttributeNames: names,
        ExpressionAttributeValues: values,
      }),
    );
  }

  async getIdempotentJobId(idemKey: string): Promise<string | undefined> {
    const r = await this.doc.send(new GetCommand({ TableName: this.table, Key: { pk: idemKey } }));
    return (r.Item as { jobId?: string } | undefined)?.jobId;
  }

  async claimIdempotency(idemKey: string, jobId: string, replaces?: string) {
    const ttl = Math.floor(Date.now() / 1000) + JOB_TTL_SEC;
    try {
      await this.doc.send(
        new PutCommand({
          TableName: this.table,
          Item: { pk: idemKey, jobId, ttl },
          ConditionExpression: replaces
            ? 'attribute_not_exists(pk) OR jobId = :replaces'
            : 'attribute_not_exists(pk)',
          ...(replaces ? { ExpressionAttributeValues: { ':replaces': replaces } } : {}),
        }),
      );
      return { claimed: true, jobId };
    } catch (err) {
      if (!(err instanceof ConditionalCheckFailedException)) throw err;
      const winner = await this.getIdempotentJobId(idemKey);
      return { claimed: false, jobId: winner ?? jobId };
    }
  }
}
