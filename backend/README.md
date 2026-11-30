# Vesper backend

AWS CDK (TypeScript) stack, Lambda handlers and the Seance Conductor for spec 02.

```
bin/vesper.ts            CDK app (loads the repo-root .env, checks the crew bundle is fresh)
lib/vesper-stack.ts      bucket, jobs table, HTTP API, 6 Lambdas, IAM, Budgets
lib/deploy-config.ts     .env -> stack configuration
src/handlers/            uploads, digest-start, digest-status, embed, synthesize, context, conductor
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
- `POST /v1/synthesize` (spec 04 requirement 6) answers a question from 1..12 result cards with 1..6
  cited bullets. Request: `{question, now, timezone, cards: [{ref, id, headline, summary?, snippets,
  createdAt}]}` (unique refs 1..12 and unique ids, at most 3 snippets of 400 characters).
  Response: `{bullets: [{text, refs}]}`.
  - Sonnet (`SONNET_MODEL_ID`) answers through the forced tool `emit_synthesizer` (2..6 bullets).
    The prompt is a typed constant in `src/crew/synthesis.ts`, not a `crew/agents/*.md` file,
    because the synthesizer is not a digestion step. Card text and the question are untrusted data:
    they sit inside delimited blocks and any of our own tags inside them are defanged.
  - The server never trusts the model: it keeps only refs that were sent, drops bullets left
    without a ref or text, de-duplicates refs, trims text and caps the list at 6. It can therefore
    return fewer than 2 bullets (one is valid, for example "the cards do not answer this").
  - When no bullet survives, or the model keeps returning invalid output, the route answers
    `502 synthesis_unavailable`. Throttling, timeouts and other Bedrock failures answer
    `502 upstream_unavailable`. The client hides the answer card on any 502.
  - Counts one unit of the per-IP `synth` quota (`VESPER_QUOTA_SYNTH_PER_DAY`, default 30).
  - The Lambda timeout is 25 s (API Gateway cuts at 29 s) and it may call Bedrock at most 3 times
    on throttling plus one repair call. Its IAM role allows only `bedrock:InvokeModel` on the
    configured Sonnet inference profile and its foundation model.
- `POST /v1/compile` (spec 04 requirement 9) turns 2..20 selected cards into one Markdown document.
  Request: `{mode: "outline" | "checklist" | "summary", now, timezone, cards: [{ref, id, headline,
  summary?, snippets, createdAt}]}` (unique refs 1..20 and unique ids). Response: `{markdown}`, at
  most 8,000 characters, with `[n]` citations of the refs that were sent.
  - Sonnet answers through the forced tool `emit_compiler`. The prompt and the output checks are in
    `src/crew/compile.ts`. Card text is untrusted data inside delimited blocks, as for synthesis.
  - The prompt forbids first person, essays, emails and letters. The server checks that too, outside
    of quoted passages: first-person words, an email opening or sign-off, prose paragraphs, HTML or
    images, a checklist without `- [ ]` items, an outline without bullets, a summary over about 180
    words, or a document with no valid citation. A document that breaks a rule goes back to the
    model once for repair, and is never returned as it is.
  - Citations to refs that were not sent are removed (`[1, 9]` becomes `[1]`). The client validates
    them again.
  - A rejected document, or invalid output twice, answers `502 synthesis_unavailable`. Throttling,
    timeouts and other Bedrock failures answer `502 upstream_unavailable`. The app shows the error
    in the result sheet with Retry, and keeps the selection.
  - Counts one unit of the same per-IP `synth` quota as `/v1/synthesize`, because both spend Sonnet.
    Same 25 s Lambda timeout and the same Sonnet-only IAM policy. Not deployed by the build: run
    `cdk deploy` once for `/v1/synthesize` and `/v1/compile` together.
