---
inclusion: always
---

# Git Workflow & Commit Discipline

## Branches

- `main` is the submission branch judges see. Agents never push to `main`.
- `develop` is the integration branch. Every milestone is committed and pushed here.
- Short-lived feature branches (`feat/<spec>-<task>`) are optional for risky work and
  merge back into `develop`.
- `develop` → `main` happens through a GitHub pull request that the human merges.

## Cadence: commit and push after every discrete milestone

A milestone is any of: a steering doc, a hook, an agent or MCP config, a finished spec
document, one completed task from a `tasks.md`, a passing test suite, or a deploy.
After each one:

1. `git status` — confirm only the intended files changed.
2. Stage the specific files by path (no blind `git add -A` when unrelated files changed).
3. Commit with a Conventional Commit message:
   `type(scope): summary` where type ∈ `feat, fix, test, docs, chore, refactor, perf, ci, build`
   and scope ∈ `kiro, spec, app, core, backend, crew, mcp, ci, docs`.
   Reference the spec task in the body: `Task: 02-capture-digestion#3.2`.
4. `git push origin develop` (always name the branch explicitly).
5. Tick the task checkbox in the matching `tasks.md` in the same commit.

Never leave a large batch uncommitted. Never commit failing analysis or failing tests
to `develop` unless the commit message says `wip:` and the next commit fixes it.

## Never

- Never add `.kiro/` or any of its subdirectories to `.gitignore`.
- Never commit secrets, `.env` files, AWS credentials, signing keys or keystores.
- Never force-push `develop` or `main`, rewrite published history, or `git reset --hard`.
- Never delete or modify `LICENSE`.
