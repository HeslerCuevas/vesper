# Requirements Document — 06 Release, Polish & Demo

## Introduction

This spec makes Vesper submission-ready. It covers:

- CI/CD for the live web URL and the Android APK;
- procedural sound and the final polish passes (accessibility, reduced motion,
  performance, first-run experience);
- the `vesper-crew` Kiro Crew App in its own public repository;
- the documentation, demo video, blog and social deliverables required by the Kiroween
  2026 rules (SRS §8) and the Definition of Done (SRS §9).

## Requirements

### Requirement 1: Continuous integration and delivery

**User Story:** As the developer, I want every push verified and every release shipped
automatically, so that the live demo and the APK are always current and working.
**Traces:** HACK-02, HACK-05, NFR-06, SRS §8.4

#### Acceptance Criteria

1. WHEN code is pushed to `develop` or a PR targets `main` THE CI SHALL run analysis, all
   Dart tests (PBT at 300 runs), backend tests and crew contract checks, and build
   `flutter build web --wasm` and `flutter build apk --release`.
2. THE CI SHALL run `flutter build ios --no-codesign` on a macOS runner to prove the iOS
   build compiles.
3. WHEN `main` changes THE deploy workflow SHALL publish the web build to the S3 +
   CloudFront hosting stack through GitHub OIDC (no stored AWS keys) and invalidate the
   CloudFront cache.
4. WHEN a tag `v*` is pushed THE release workflow SHALL build a signed release APK and
   attach it to a GitHub Release with notes. The keystore SHALL come from encrypted
   GitHub secrets.
5. THE hosting stack SHALL serve the app over HTTPS with SPA fallback routing, long-cache
   hashed assets, no-cache `index.html`, and correct MIME types for `.wasm` and `.mjs`.
6. THE live URL SHALL stay free for judges and reachable through Jan 29, 2027, without
   relying on the developer's machine.

### Requirement 2: Procedural sound

**User Story:** As a judge, I want subtle tactile sounds that I can switch off, so that the
interface feels physical without being annoying.
**Traces:** REQ-POL-01, NFR-07

#### Acceptance Criteria

1. THE app SHALL synthesize, with no audio files, a parchment whisper (inspection open), a
   crystal chime (digestion complete) and an ember crackle (ash dissolve).
2. THE sounds SHALL be muted by default. The header toggle SHALL unmute them, and audio
   SHALL unlock on the first user gesture, per browser autoplay policy.
3. THE sounds SHALL stay subtle: peak output below −18 dBFS and length under 1.2 s.
4. THE sound engine SHALL work on web (Web Audio) and on Android/iOS (generated PCM
   playback) through one interface.

### Requirement 3: Accessibility, reduced motion and performance audit

**User Story:** As any user, I want the haunting UI to stay readable, operable and smooth,
so that style never costs usability.
**Traces:** GR-05, REQ-POL-03, NFR-03, NFR-05

#### Acceptance Criteria

1. EVERY screen SHALL pass an automated contrast check (text ≥ 4.5:1) in fresh, misted and
   urgent states, plus Flutter's accessibility guideline tests (tap targets, labels,
   contrast).
2. EVERY interactive control SHALL have a semantic label, and the main flows (capture,
   search, open card, complete task) SHALL work with keyboard only and with a screen reader.
3. WITH reduced motion on, EVERY spooky mechanic SHALL show its static equivalent, and no
   functional state SHALL be lost.
4. THE web build SHALL sustain ≥ 55 FPS at 1280×720 while scrolling the Guest Vault with
   mist, embers and the lantern active, and in the Astral Sea, on the reference laptop.
5. THE initial web load (first meaningful paint of the stream) SHALL take under 4 s on a
   typical broadband connection.

### Requirement 4: First-run "aha" in 15 seconds

**User Story:** As a judge, I want to understand and feel the product immediately, so that
I keep exploring.
**Traces:** REQ-DEMO-01, REQ-DEMO-02, SRS §2.1 (persona 3)

#### Acceptance Criteria

1. WHEN the app opens for the first time THE stream SHALL show the Guest Vault with a
   dismissible one-line welcome strip ("This is a guest vault. Drop anything below — Vesper
   organizes it for you.") and 3 suggested actions: try a search, open the expiring note,
   and visit the Astral Sea.
2. THE first viewport at 1280×720 SHALL show at least one misted card, one ember card, one
   voice card with an EVP waveform, the contradiction badge and the capture bar.
3. THE welcome strip SHALL NOT block input (GR-02) and SHALL never reappear once dismissed.

### Requirement 5: Vault export and insights import

**User Story:** As a power user of Kiro Crew, I want to hand my vault to the Séance Crew
running on my own machine and bring the results back, so that deep nightly digestion
happens on my terms.
**Traces:** Best Kiro Crew App, SRS §8.2 item 3

#### Acceptance Criteria

1. THE Settings screen SHALL offer "Export vault" (a `VaultSnapshot` JSON plus media
   archive) and "Import insights" (a `.vesper-insights.json` file).
2. THE insights file SHALL contain only additive changes: new threads, contradictions,
   dossier traits, serendipity pairs and Memory Echo digests, each referencing existing
   card IDs.
3. WHEN insights are imported THE app SHALL validate them against `contracts/`, skip
   entries that reference unknown cards, apply the rest through the normal repositories,
   and report counts.
4. Importing insights SHALL NEVER delete or overwrite raw inputs or user-edited fields.

### Requirement 6: The `vesper-crew` Kiro Crew App

**User Story:** As a judge for Best Kiro Crew App, I want the Séance Crew as an installable
Kiro Crew app in its own public repo, so that I can see and run the multi-agent pipeline.
**Traces:** SRS §8.2 item 3, HACK-02

#### Acceptance Criteria

1. THE repository `github.com/HeslerCuevas/vesper-crew` SHALL be public, under the same
   GitHub account, MIT licensed, and installable with
   `kirocrew app install https://github.com/HeslerCuevas/vesper-crew.git`.
2. THE app manifest (`app.json`) SHALL declare:
   - the five crew agents (Archivist, Seer, Medium, Chronomancer, Oracle) plus a
     Conductor agent;
   - skills `vesper-digest`, `vesper-midnight-seance` and `vesper-seed-vault`;
   - the `vesper-vault` MCP server;
   - a nightly `midnight-seance` cron (disabled until configured).
3. THE crew prompts and schemas in `vesper-crew` SHALL be generated from `vesper/crew/` by a
   sync script, with a recorded source commit, and SHALL NOT be edited by hand.
4. THE `vesper-vault` MCP server shipped with the app SHALL add write tools
   `propose_threads`, `propose_contradictions`, `propose_dossier_traits`,
   `propose_serendipity` and `write_insights`. They SHALL write only to an insights
   file, never to the vault export.
5. WHEN the Midnight Séance cron runs THE Conductor SHALL load the configured vault
   export, re-weave threads, sweep for contradictions, refresh dossiers, pick tomorrow's
   serendipity pair, compose a Memory Echo digest, write `.vesper-insights.json`, and
   deliver a short digest to the user through Kiro Crew `send_message` (dashboard or the
   user's connected channel).
6. THE repository README SHALL describe every agent, skill, tool and cron, include an
   architecture diagram and a sample run, and link back to the Vesper repo and live URL.

### Requirement 7: Documentation and write-ups

**User Story:** As a judge, I want clear docs, so that I can run, inspect and understand
the project quickly.
**Traces:** HACK-02, HACK-04, SRS §8.4, SRS §9

#### Acceptance Criteria

1. THE `README.md` SHALL include: overview, a screenshot/GIF hero, the live web URL, APK
   download instructions, feature list, architecture, local setup (app, backend, crew),
   environment variables, testing (including PBT), the "Built with Kiro" section, and
   the license.
2. `docs/KIRO_ECOSYSTEM.md` SHALL list every spec, steering doc, hook, custom agent, MCP
   server, Kiro Crew app, skill and power used, with how each one helped.
3. `docs/PBT_REPORT.md` SHALL list each property (P1–P10), its runs, and the
   counterexamples found and fixed during development.
4. `docs/ASSET_LICENSES.md` SHALL list every font, icon set and seed asset with its
   license or provenance.
5. `docs/SUBMISSION_CHECKLIST.md` SHALL track every HACK rule and bonus prize requirement
   with its status.

### Requirement 8: Demo video, blog and social

**User Story:** As the developer, I want polished presentation assets, so that Vesper
scores on Presentation and qualifies for the Blog and Social Blitz prizes.
**Traces:** HACK-06, HACK-07, SRS §8.2 items 4–6

#### Acceptance Criteria

1. `docs/DEMO_VIDEO_SCRIPT.md` SHALL script a video under 3:00 covering, end to end:
   - instant capture → silent digestion;
   - mist and lantern;
   - search with the planchette and a cited answer;
   - contradiction;
   - Astral Sea;
   - Grimoire with micro-steps;
   - the ash dissolve;
   - the mobile APK;
   - a Kiro and Kiro Crew montage.

   It SHALL use only procedural or no music.
2. THE recorded video SHALL be public on YouTube, under 180 seconds, in English, with
   captions.
3. `docs/BLOG_DRAFT.md` SHALL be a post for Dev.to, Hashnode or Medium that states it was
   written for the Kiroween 2026 hackathon and explains how spec-driven development,
   hooks, steering, PBT and Kiro Crew shaped Vesper.
4. `docs/SOCIAL_POST.md` SHALL draft a post that begins with `#KiroweenHackathon26`, with
   original Kiro insights and app visuals.

### Requirement 9: Submission readiness

**User Story:** As the developer, I want a final verification pass, so that nothing
disqualifies the entry.
**Traces:** SRS §8.1, SRS §9

#### Acceptance Criteria

1. BEFORE Dec 1, 2026, 12:00 PM PT the developer SHALL have requested Kiro credits (a
   reminder task).
2. BEFORE submission, `main` SHALL contain all work, and both repositories SHALL be public,
   with LICENSE detected in GitHub's About panel and `.kiro/` visible.
3. EVERY checkbox in SRS §9 SHALL be verified on the live URL and the released APK, with
   evidence linked in `docs/SUBMISSION_CHECKLIST.md`.
4. THE submission SHALL be completed before Dec 4, 2026, 2:00 PM PT, with a target of
   Dec 4, 10:00 AM PT.
