// Lazily created AWS clients, shared across invocations of a warm container.
import { BedrockRuntimeClient } from '@aws-sdk/client-bedrock-runtime';
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { LambdaClient } from '@aws-sdk/client-lambda';
import { S3Client } from '@aws-sdk/client-s3';
import { SSMClient } from '@aws-sdk/client-ssm';
import { TranscribeClient } from '@aws-sdk/client-transcribe';
import { DynamoDBDocumentClient } from '@aws-sdk/lib-dynamodb';
import { DynamoJobStore } from './jobs';
import { DynamoQuotaStore, createSaltProvider, type QuotaDeps } from './quota';
import { loadConfig, type Config } from './config';

function once<T>(make: () => T): () => T {
  let value: T | undefined;
  return () => (value ??= make());
}

export const dynamo = once(() =>
  DynamoDBDocumentClient.from(new DynamoDBClient({}), {
    marshallOptions: { removeUndefinedValues: true },
  }),
);

/**
 * Presigned URLs from SDK v3 add a CRC32 checksum query parameter by default, which browsers
 * and plain HTTP clients cannot satisfy. WHEN_REQUIRED keeps the URL to the signed
 * Content-Type and Content-Length only.
 */
export const s3 = once(
  () => new S3Client({ requestChecksumCalculation: 'WHEN_REQUIRED', responseChecksumValidation: 'WHEN_REQUIRED' }),
);
export const bedrock = once(() => new BedrockRuntimeClient({}));
export const lambda = once(() => new LambdaClient({}));
export const ssm = once(() => new SSMClient({}));
export const transcribe = once(() => new TranscribeClient({}));

export const config = once<Config>(() => loadConfig());

export const jobStore = once(() => new DynamoJobStore(dynamo(), config().jobsTable));

export const quotaDeps = once<QuotaDeps>(() => {
  const c = config();
  return {
    store: new DynamoQuotaStore(dynamo(), c.jobsTable),
    salt: createSaltProvider({ ssm: ssm(), paramName: c.quotaSaltParam, fallback: c.quotaSaltFallback }),
    limits: c.quotaLimits,
  };
});
