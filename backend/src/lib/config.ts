// Runtime configuration for the Lambdas. Everything comes from environment variables that the
// CDK stack sets. Model ids are never hardcoded in handlers (steering/tech.md): the defaults
// below are only the fallback when a variable is unset.

/** Cross-region inference profiles (US). The stack swaps the prefix for eu./apac. regions. */
export const DEFAULT_HAIKU_MODEL_ID = 'us.anthropic.claude-haiku-4-5-20251001-v1:0';
export const DEFAULT_SONNET_MODEL_ID = 'us.anthropic.claude-sonnet-4-5-20250929-v1:0';
export const DEFAULT_EMBED_MODEL_ID = 'amazon.titan-embed-text-v2:0';
export const EMBED_DIMENSIONS = 512;

export const QUOTA_KINDS = ['digest', 'embed', 'synth', 'context', 'upload'] as const;
export type QuotaKind = (typeof QUOTA_KINDS)[number];

export const DEFAULT_QUOTA_LIMITS: Record<QuotaKind, number> = {
  digest: 60,
  embed: 200,
  synth: 30,
  context: 200,
  upload: 100,
};

export interface Config {
  mediaBucket: string;
  jobsTable: string;
  conductorFunction: string;
  haikuModelId: string;
  sonnetModelId: string;
  embedModelId: string;
  quotaLimits: Record<QuotaKind, number>;
  /** SSM parameter holding the IP-hash salt (SecureString). */
  quotaSaltParam: string;
  /** Used when the SSM parameter does not exist. */
  quotaSaltFallback: string;
  contextUserAgent: string;
}

function positiveInt(raw: string | undefined, fallback: number): number {
  const n = raw === undefined ? NaN : Number.parseInt(raw, 10);
  return Number.isInteger(n) && n > 0 ? n : fallback;
}

function nonEmpty(raw: string | undefined, fallback: string): string {
  const v = raw?.trim();
  return v ? v : fallback;
}

export function loadConfig(env: NodeJS.ProcessEnv = process.env): Config {
  return {
    mediaBucket: nonEmpty(env.MEDIA_BUCKET, ''),
    jobsTable: nonEmpty(env.JOBS_TABLE, ''),
    conductorFunction: nonEmpty(env.CONDUCTOR_FUNCTION_NAME, ''),
    haikuModelId: nonEmpty(env.HAIKU_MODEL_ID, DEFAULT_HAIKU_MODEL_ID),
    sonnetModelId: nonEmpty(env.SONNET_MODEL_ID, DEFAULT_SONNET_MODEL_ID),
    embedModelId: nonEmpty(env.EMBED_MODEL_ID, DEFAULT_EMBED_MODEL_ID),
    quotaLimits: {
      digest: positiveInt(env.QUOTA_DIGEST_PER_DAY, DEFAULT_QUOTA_LIMITS.digest),
      embed: positiveInt(env.QUOTA_EMBED_PER_DAY, DEFAULT_QUOTA_LIMITS.embed),
      synth: positiveInt(env.QUOTA_SYNTH_PER_DAY, DEFAULT_QUOTA_LIMITS.synth),
      context: positiveInt(env.QUOTA_CONTEXT_PER_DAY, DEFAULT_QUOTA_LIMITS.context),
      upload: positiveInt(env.QUOTA_UPLOAD_PER_DAY, DEFAULT_QUOTA_LIMITS.upload),
    },
    quotaSaltParam: nonEmpty(env.QUOTA_SALT_PARAM, '/vesper/quota-salt'),
    quotaSaltFallback: nonEmpty(env.QUOTA_SALT_FALLBACK, 'vesper-dev-salt'),
    contextUserAgent: nonEmpty(
      env.CONTEXT_USER_AGENT,
      'Vesper/0.1 (hackathon app; https://github.com/HeslerCuevas/vesper)',
    ),
  };
}

/** Throws when a required infrastructure variable is missing (fail fast on cold start). */
export function requireConfig<K extends keyof Config>(config: Config, ...keys: K[]): void {
  for (const k of keys) {
    const v = config[k];
    if (v === '' || v === undefined) throw new Error(`Missing required environment variable for ${String(k)}`);
  }
}
