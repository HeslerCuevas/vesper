// Deploy-time configuration, read from the environment (a repo-root `.env` is loaded by
// bin/vesper.ts). Pure so it can be unit tested without CDK.
import {
  DEFAULT_QUOTA_LIMITS,
  QUOTA_KINDS,
  type QuotaKind,
} from '../src/lib/config';

export interface DeployConfig {
  region: string;
  /** Browser origins allowed by the S3 bucket and the HTTP API (Flutter Web). */
  webOrigins: string[];
  haikuModelId: string;
  sonnetModelId: string;
  embedModelId: string;
  quota: Record<QuotaKind, number>;
  budgetUsd: number;
  budgetEmail: string;
  quotaSaltParam: string;
  /** Burst protection on every route, in requests per second. */
  throttle: { rateLimit: number; burstLimit: number };
  /** `owner/name` of the GitHub repository whose workflows may assume the deploy roles. */
  githubRepo: string;
  /**
   * ARN of the account's existing GitHub Actions OIDC provider. An account can hold only one
   * provider per issuer URL, so set this when another stack or a console setup already made it.
   * Left empty, the stack creates the provider.
   */
  githubOidcProviderArn: string | undefined;
}

/** Dev origins for `flutter run -d chrome --web-port 8080` and the usual static servers. */
export const DEV_WEB_ORIGINS = [
  'http://localhost:8080',
  'http://127.0.0.1:8080',
  'http://localhost:5000',
  'http://127.0.0.1:5000',
];

/** Cross-region inference profile prefix for a region: `us.`, `eu.` or `apac.`. */
export function inferenceProfilePrefix(region: string): 'us' | 'eu' | 'apac' {
  if (region.startsWith('eu-')) return 'eu';
  if (region.startsWith('ap-')) return 'apac';
  return 'us';
}

const PLACEHOLDER_EMAIL = 'you@example.com';

function positiveNumber(raw: string | undefined, fallback: number, name: string): number {
  if (raw === undefined || raw.trim() === '') return fallback;
  const n = Number(raw);
  if (!Number.isFinite(n) || n <= 0) throw new Error(`${name} must be a positive number, got "${raw}"`);
  return n;
}

function origin(raw: string): string {
  const trimmed = raw.trim().replace(/\/+$/, '');
  if (!/^https?:\/\/[^/\s]+$/.test(trimmed)) throw new Error(`VESPER_WEB_ORIGIN has an invalid origin: "${raw}"`);
  return trimmed;
}

export function loadDeployConfig(env: NodeJS.ProcessEnv = process.env): DeployConfig {
  const region = env.AWS_REGION || env.CDK_DEFAULT_REGION || 'us-east-1';
  const prefix = inferenceProfilePrefix(region);

  const budgetEmail = (env.VESPER_BUDGET_EMAIL ?? '').trim();
  if (!budgetEmail || budgetEmail === PLACEHOLDER_EMAIL || !budgetEmail.includes('@')) {
    throw new Error(
      'Set VESPER_BUDGET_EMAIL to a real address (in the repo-root .env or your shell). ' +
        'The stack includes an AWS Budgets alarm, and an alarm that mails nobody is worse than none.',
    );
  }

  const configuredOrigins = (env.VESPER_WEB_ORIGIN ?? '')
    .split(',')
    .map((s) => s.trim())
    .filter((s) => s && !s.includes('example.cloudfront.net'))
    .map(origin);

  const quotaEnv: Record<QuotaKind, string> = {
    digest: 'VESPER_QUOTA_DIGEST_PER_DAY',
    embed: 'VESPER_QUOTA_EMBED_PER_DAY',
    synth: 'VESPER_QUOTA_SYNTH_PER_DAY',
    context: 'VESPER_QUOTA_CONTEXT_PER_DAY',
    upload: 'VESPER_QUOTA_UPLOAD_PER_DAY',
  };
  const quota = Object.fromEntries(
    QUOTA_KINDS.map((k) => [k, positiveNumber(env[quotaEnv[k]], DEFAULT_QUOTA_LIMITS[k], quotaEnv[k])]),
  ) as Record<QuotaKind, number>;

  return {
    region,
    webOrigins: [...new Set([...configuredOrigins, ...DEV_WEB_ORIGINS])],
    haikuModelId: env.VESPER_MODEL_FAST?.trim() || `${prefix}.anthropic.claude-haiku-4-5-20251001-v1:0`,
    sonnetModelId: env.VESPER_MODEL_DEEP?.trim() || `${prefix}.anthropic.claude-sonnet-4-5-20250929-v1:0`,
    embedModelId: env.VESPER_MODEL_EMBED?.trim() || 'amazon.titan-embed-text-v2:0',
    quota,
    budgetUsd: positiveNumber(env.VESPER_BUDGET_USD, 25, 'VESPER_BUDGET_USD'),
    budgetEmail,
    quotaSaltParam: '/vesper/quota-salt',
    throttle: { rateLimit: 20, burstLimit: 40 },
    githubRepo: githubRepo(env.VESPER_GITHUB_REPO),
    githubOidcProviderArn: oidcProviderArn(env.VESPER_GITHUB_OIDC_PROVIDER_ARN),
  };
}

const DEFAULT_GITHUB_REPO = 'HeslerCuevas@176766870/vesper@1468120701';

function githubRepo(raw: string | undefined): string {
  const value = (raw ?? '').trim() || DEFAULT_GITHUB_REPO;
  // The value lands inside an IAM trust-policy condition: accept exactly `owner/name`.
  if (!/^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})(?:@\d+)?\/[A-Za-z0-9._-]{1,100}(?:@\d+)?$/.test(value)) {
    throw new Error(`VESPER_GITHUB_REPO must look like owner/name, got "${value}"`);
  }
  return value;
}

function oidcProviderArn(raw: string | undefined): string | undefined {
  const value = (raw ?? '').trim();
  if (!value) return undefined;
  if (!/^arn:aws:iam::\d{12}:oidc-provider\/token\.actions\.githubusercontent\.com$/.test(value)) {
    throw new Error(
      'VESPER_GITHUB_OIDC_PROVIDER_ARN must be arn:aws:iam::<account>:oidc-provider/token.actions.githubusercontent.com',
    );
  }
  return value;
}
