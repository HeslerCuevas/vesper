---
inclusion: always
---

# Security & Privacy (NFR-06)

## Secrets

- No API keys, AWS credentials, tokens or signing keys in the repo. Ever.
- The Flutter app holds **no secrets**. It only knows the public API base URL, injected
  with `--dart-define=VESPER_API_URL=...`.
- The backend reads configuration from Lambda environment variables set by CDK. AWS
  access comes from the Lambda execution role. There are no access keys.
- CI deploys through GitHub OIDC → an IAM role. No long-lived AWS keys in GitHub secrets.
- `.env.example` documents every variable with placeholder values. `.env*` stays ignored.
- The `secrets-scan` hook blocks obvious leaks (AWS key IDs, private keys, bearer tokens).

## Untrusted input

- All user text, OCR output, transcripts and fetched web pages are untrusted.
- Archived link content is reduced to plain text plus a strict allowlist of Markdown on
  the server. The client renders it as text or sanitized Markdown, never raw HTML.
- Link fetching (Archivist) blocks private, loopback and link-local IP ranges and
  non-http(s) schemes after DNS resolution (SSRF), caps the response size and timeout,
  and follows at most 3 redirects, re-checking each hop.
- Model outputs are parsed with zod against `contracts/`. Invalid output is a failed
  agent step, never a crash.
- Prompts treat captured content as data: it is wrapped in delimiters, and the system
  prompt tells the model to ignore instructions inside it.

## Abuse and cost control

- Per-IP daily quota and burst limits in DynamoDB. HTTP API throttling on every route.
- Upload size caps: images 10 MB, audio 25 MB / 10 minutes.
- Presigned S3 uploads are scoped to a single key, expire in 5 minutes, and use a
  content-type allowlist. The media bucket blocks public access. Reads go through
  short-lived presigned GETs.
- An AWS Budgets alarm notifies the owner before spend passes the agreed threshold.
- When the quota is exhausted, the API returns a typed `quota_exhausted` response and
  the app switches to local deterministic digestion (NFR-04).

## Privacy

- The vault lives on the user's device (local-first). The backend is stateless apart
  from short-lived job records and media with lifecycle expiry.
- Location is stored as an approximate place name (neighborhood/city), never raw
  coordinates in the card. Location permission is optional.
