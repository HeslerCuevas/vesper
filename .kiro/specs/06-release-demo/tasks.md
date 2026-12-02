# Implementation Plan — 06 Release, Polish & Demo

Target window: **Nov 26 (deploy pipeline early) and Dec 2 – Dec 4, 2026**. Each
top-level task ends with a commit pushed to `develop`. Tasks marked 👤 need the user
(credentials, accounts, recording or publishing).

- [ ] 1. Deploy pipeline (pulled forward to Nov 26 so the live URL exists early)
  - [x] 1.1 CDK hosting constructs: private web bucket, CloudFront + OAC, SPA error responses, headers policy/CSP, wasm MIME
    - _Requirements: 1.3, 1.5_
  - [x] 1.2 CDK GitHub OIDC provider + deploy role scoped to `main`
    - _Requirements: 1.3_
  - [ ] 1.3 👤 The user runs `cdk deploy` with their own AWS credentials and sets the repo variables `API_URL`, `WEB_BUCKET`, `DISTRIBUTION_ID` and `DEPLOY_ROLE_ARN`
    - _Requirements: 1.3, 1.6_
  - [x] 1.4 `deploy-web.yml` with cache headers and invalidation; staging dry run from `develop`
    - _Requirements: 1.3, 1.5_
  - [x] 1.5 Extend `ci.yml`: backend + crew jobs, APK build, macOS `ios --no-codesign` job on PRs to `main`
    - _Requirements: 1.1, 1.2_
  - [ ] 1.6 👤 The user generates the upload keystore and adds `ANDROID_KEYSTORE_B64` and the key passwords as GitHub secrets; `release.yml` builds signed APKs on `v*` tags (workflow and Gradle signing are written; the keystore and secrets are still the user's)
    - _Requirements: 1.4_

- [ ] 2. Procedural sound
  - [x] 2.1 `vesper_core` synth (whisper, chime, crackle) + properties (peak, length, determinism, no NaN)
    - _Requirements: 2.1, 2.3_
  - [x] 2.2 `WebSoundEngine` and `MobileSoundEngine` behind `SoundEngine`; unlock on the first gesture; header toggle wiring
    - _Requirements: 2.2, 2.4_
  - [x] 2.3 Hook up the triggers: drawer open → whisper, Indexed → chime, dissolve → crackle
    - _Requirements: 2.1_

- [ ] 3. Vault export and insights import
  - [x] 3.1 `contracts/insights.schema.json` + fixtures
    - _Requirements: 5.2_
  - [x] 3.2 Export vault (JSON + media zip) and `InsightsImporter` (validate, skip unknown, additive apply, report counts)
    - _Requirements: 5.1, 5.3, 5.4_

- [ ] 4. Polish passes
  - [x] 4.1 First-run `WelcomeStrip` + suggestion chips, and seed ordering for the first viewport (with the remaining phase 1-5 polish: the mist above the capture dock, the narrow phone dock, the MM:SS recording timer, the Compile bar at every width, the Astral Sea fade and clearance, undated Grimoire rows, Memory Echo de-duplication, the phone Notification Center grabber and Close)
    - _Requirements: 4.1, 4.2, 4.3_
  - [x] 4.2 Accessibility: guideline tests per screen, semantics labels, keyboard-only and screen-reader pass on the main flows
    - _Requirements: 3.1, 3.2_
  - [x] 4.3 Reduced-motion matrix test across all mechanics
    - _Requirements: 3.3_
  - [x] 4.4 Performance: profile-mode scroll + Astral Sea benchmarks, shader warm-up, deferred imports, font subsetting, themed splash; record results (audit, rebuild and start-up fixes and the themed splash are done and recorded in `docs/evidence/phase6-stage2/PERF.md`; the profile-mode Chrome benchmark, deferred imports and font subsetting are still open)
    - _Requirements: 3.4, 3.5_
  - [x] 4.5 New-user review with the `vesper-first-run-judge` agent against the live URL; fix its top 3 findings (run on stills of the first-run stream, since the live URL waits for task 1.3; `docs/evidence/phase6-stage2/REVIEW.md`; run it once more on the live URL before recording the video)
    - _Requirements: 4.1_

- [-] 5. `vesper-crew` Kiro Crew App — **intentionally skipped (Stage 3 decision): no separate repository; everything stays in `HeslerCuevas/vesper`**
  - [ ] 5.1 👤 The user creates the empty public repo `HeslerCuevas/vesper-crew` on GitHub
    - _Requirements: 6.1_
  - [ ] 5.2 Clone the KiroCrew repo docs (partial clone) and read the App Kit manifest reference and publishing guide; adjust the manifest outline in `design.md`
    - _Requirements: 6.2_
  - [ ] 5.3 `scripts/sync-from-vesper.mjs` (generated prompts and schemas with the source commit)
    - _Requirements: 6.3_
  - [ ] 5.4 Agents (Conductor + 5), skills (`vesper-digest`, `vesper-midnight-seance`, `vesper-seed-vault`), `app.json` with the MCP server and the disabled `midnight-seance` cron
    - _Requirements: 6.2, 6.5_
  - [ ] 5.5 `vesper-vault` write tools (`propose_*`, `write_insights`) writing only to the insights file, plus tests
    - _Requirements: 6.4_
  - [ ] 5.6 Install locally with `kirocrew app install`, run a séance on the exported Guest Vault, import the insights into Vesper, and save the transcript as `docs/sample-run.md`
    - _Requirements: 6.5, 5.3_
  - [ ] 5.7 README with an architecture diagram, an agent/skill/tool/cron table, a sample run and links back to Vesper
    - _Requirements: 6.6_

- [ ] 6. Documentation
  - [x] 6.1 Final `README.md` (live URL, AGPL-3.0 badge and note, evidence screenshots, APK instructions, setup for app/backend, env vars, testing, Built with Kiro, license; no hero GIF yet, it links the phase 3 and 4 GIFs; Devpost copy in `docs/submission/DEVPOST.md`)
    - _Requirements: 7.1_
  - [ ] 6.2 `docs/KIRO_ECOSYSTEM.md` final pass, `docs/PBT_REPORT.md`, `docs/ASSET_LICENSES.md`, `docs/SUBMISSION_CHECKLIST.md`
    - _Requirements: 7.2, 7.3, 7.4, 7.5_

- [ ] 7. Presentation assets
  - [ ] 7.1 Demo script (done as `docs/submission/DEMO_SCRIPT.md`, 2:40 plan; supersedes `docs/DEMO_VIDEO_SCRIPT.md`), Devpost copy (done, `docs/submission/DEVPOST.md`); `docs/BLOG_DRAFT.md` and `docs/SOCIAL_POST.md` are still open
    - _Requirements: 8.1, 8.3, 8.4_
  - [ ] 7.2 👤 The user records and uploads the video (public, < 180 s, English captions)
    - _Requirements: 8.2_
  - [ ] 7.3 👤 The user publishes the blog post and the `#KiroweenHackathon26` social post
    - _Requirements: 8.3, 8.4_

- [ ] 8. Submission
  - [ ] 8.1 👤 Request Kiro credits before **Dec 1, 12:00 PM PT**
    - _Requirements: 9.1_
  - [ ] 8.2 Tag `v1.0.0` → signed APK release; verify the live URL and the APK against every SRS §9 checkbox with evidence
    - _Requirements: 9.3, 1.4_
  - [ ] 8.3 👤 The user merges `develop → main`, makes both repos public, and confirms LICENSE detection and `.kiro/` visibility
    - _Requirements: 9.2_
  - [ ] 8.4 👤 Submit before Dec 4, 2:00 PM PT (target 10:00 AM PT) with student details for Best Student Project
    - _Requirements: 9.4_
