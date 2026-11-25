# Crew evals

`npm run eval` (in `backend/`) runs each Seance Crew agent against its golden fixtures on the
live Bedrock models and writes `report.md` and `report.json` here. Commit the report whenever a
prompt or the capture-meta block changes (spec 02 Requirement 11.2). A schema validity below 100%
exits non-zero.

- `fixtures/<agent>.json`: at least 6 fixtures per agent, each with its input and an `expect` block.
  Seer inputs point at the generated PNGs in `fixtures/seer/`.
- `score.ts`: key-field checks (headline, entities, dates, table shape, contradiction detected).
  Pure functions, covered offline by `backend/test/crew/evals.test.ts`.
- `run.ts`: the runner. Answers pass through the same sanitizers the Conductor applies.
- `npm run eval -- --agent=oracle` runs one agent and does not overwrite the report.
- `npm run eval -- --dry` only validates the fixtures.

Needs an AWS profile with Bedrock access in `us-east-1` (`aws sso login` or `aws configure`).
