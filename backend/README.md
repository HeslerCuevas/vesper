# Vesper backend

AWS CDK (TypeScript) stack, Lambda handlers and the Seance Conductor for spec 02.

```
bin/vesper.ts            CDK app (loads the repo-root .env, checks the crew bundle is fresh)
lib/vesper-stack.ts      bucket, jobs table, HTTP API, 6 Lambdas, IAM, Budgets
lib/deploy-config.ts     .env -> stack configuration
src/handlers/            uploads, digest-start, digest-status, embed, context, conductor
src/conductor/           the crew DAG runner
src/crew/                Bedrock Converse wrapper, prompt assembly, generated prompt bundle
src/lib/                 quota, jobs, SSRF-safe fetch, readability, palette, image, Transcribe
src/contracts/           zod mirrors of contracts/ and crew/schemas/
test/                    vitest + fast-check
```

## Commands

```powershell
npm ci
npm test                # regenerates the crew bundle, then runs every test
npm run typecheck
$env:VESPER_BUDGET_EMAIL = "you@yourdomain.com"
npm run synth           # esbuild bundles locally, no Docker
```

## Prompts and schemas are bundled, not read

`crew/agents/*.md` and `crew/schemas/*.output.schema.json` are compiled into
`src/crew/generated.ts` by `scripts/gen-crew.mjs`. The Conductor therefore reads no files at
runtime. `npm test`, `npm run synth` and `npm run deploy` regenerate it, and `cdk` refuses to
synthesize when it is stale. Commit the regenerated file with the prompt change.

## Configuration

Deploy-time values come from the repo-root `.env` (see `.env.example`) or your shell.

| Variable | Meaning |
|---|---|
| `VESPER_BUDGET_EMAIL` | Required. Receives the AWS Budgets alerts. |
| `VESPER_BUDGET_USD` | Monthly budget, default 25. |
| `VESPER_WEB_ORIGIN` | Deployed web origin(s), comma separated. Localhost dev origins are always allowed. |
| `VESPER_MODEL_FAST` / `VESPER_MODEL_DEEP` / `VESPER_MODEL_EMBED` | Override the Bedrock model ids. They reach the Lambdas as `HAIKU_MODEL_ID`, `SONNET_MODEL_ID` and `EMBED_MODEL_ID`. |
| `VESPER_QUOTA_*_PER_DAY` | Per-IP daily quotas. |

Defaults: the cross-region inference profiles `us.anthropic.claude-haiku-4-5-20251001-v1:0` and
`us.anthropic.claude-sonnet-4-5-20250929-v1:0` (the prefix follows the region: `eu.`, `apac.`), and
`amazon.titan-embed-text-v2:0` at 512 dimensions.

## IP hashing salt (optional but recommended)

Quota counters key on `sha256(salt:ip)`. The Lambdas read the salt from the SSM SecureString
`/vesper/quota-salt` and fall back to a stack-derived value when it does not exist:

```powershell
$salt = [Convert]::ToBase64String((1..32 | ForEach-Object { Get-Random -Maximum 256 }) -as [byte[]])
aws ssm put-parameter --name /vesper/quota-salt --type SecureString --value $salt --profile <profile>
```

## Behavior notes

- `POST /v1/uploads` signs one key, one Content-Type and one exact Content-Length into a 5 minute
  PUT URL. The client must send the normalized MIME type (no `;codecs=...`).
- `POST /v1/digest` is idempotent on `cardId + contentHash + steps`. A retry of only the failed
  steps is a different step set, so it starts a new job. Prerequisite steps run internally and are
  not reported.
- Archivist starts when its inputs are ready: it waits for the Transcribe words and the Seer's
  reading of any images, so voice-only and screenshot-only captures still get a headline.
- The Conductor never fails a job because one step failed. It fails the job only when every step
  that ran failed.
- PDF links are stored as links without a text snapshot (no PDF text extraction yet).
