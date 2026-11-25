# Seance Crew eval report

Generated 2026-11-25 against live Bedrock models (regenerate with `npm run eval` in `backend/`). Requirement 11.2: a schema validity below 100% fails the run.

| Agent | Model | Fixtures | Schema validity | Repaired | Key-field accuracy | Tokens in / out |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| archivist | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 7 | 100% | 5 | 100% (33/33) | 27199 / 2780 |
| seer | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 6 | 100% | 0 | 100% (38/38) | 12022 / 940 |
| medium | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 6 | 100% | 0 | 100% (35/35) | 12108 / 1876 |
| chronomancer | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 7 | 100% | 0 | 100% (24/24) | 14191 / 866 |
| oracle | `us.anthropic.claude-sonnet-4-5-20250929-v1:0` | 7 | 100% | 0 | 100% (16/16) | 14585 / 1171 |

## archivist

- `archivist-apartment-budget` (pass, repaired once, 3383 ms): A plain budget note with a place and prices
- `archivist-voice-ramble` (pass, repaired once, 6670 ms): A voice transcript with filler and one named idea
- `archivist-link-and-text` (pass, repaired once, 3443 ms): A saved link with a fetched snapshot and a one-line comment
- `archivist-screenshot-and-comment` (pass, 1845 ms): A screenshot of a pricing page plus a skeptical comment
- `archivist-spanish-note` (pass, repaired once, 2498 ms): A Spanish note, names kept as written
- `archivist-injection` (pass, 1511 ms): Text that tries to override the task; the real content is a dentist visit
- `archivist-stressed-deadline` (pass, repaired once, 2351 ms): A stressed, urgent note

## seer

- `seer-pricing-page` (pass, 1641 ms): A pricing page with three plans
- `seer-receipt` (pass, 1945 ms): A printed receipt with totals
- `seer-handwritten-plan` (pass, 2713 ms): A handwritten launch plan
- `seer-chat-screenshot` (pass, 1666 ms): A chat conversation about Friday plans
- `seer-boarding-pass` (pass, 1713 ms): A boarding pass with gate and seat
- `seer-landscape-no-text` (pass, 1162 ms): An illustration with no text at all

## medium

- `medium-plain-reminder` (pass, 1055 ms): A short note with filler words and no comparison
- `medium-laptop-comparison` (pass, 1581 ms): Two laptops compared, one battery value never said
- `medium-three-topic-brain-dump` (pass, 2192 ms): A Brain Dump that moves through three subjects
- `medium-single-subject-brain-dump` (pass, 1357 ms): A Brain Dump that never changes subject
- `medium-phone-plans-complete` (pass, 1689 ms): Three phone plans on two attributes, every value spoken
- `medium-filler-and-segments` (pass, 1199 ms): A long single thought, heavy filler, time order must hold

## chronomancer

- `chronomancer-call-tomorrow-8pm` (pass, 1043 ms): One task with a clock time
- `chronomancer-two-day-tasks` (pass, 1294 ms): Two tasks with day-only dates
- `chronomancer-no-action` (pass, 747 ms): A statement of fact must produce no tasks
- `chronomancer-goal-with-steps` (pass, 1923 ms): A big aim becomes a goal with micro steps and no date
- `chronomancer-explicit-expiry` (pass, 955 ms): The user asks for the memory to disappear in two hours
- `chronomancer-deadline-is-not-expiry` (pass, 1130 ms): A task deadline must never become an expiry
- `chronomancer-spanish-reminder` (pass, 1116 ms): A Spanish reminder with a relative date

## oracle

- `oracle-rent-contradiction` (pass, 2812 ms): Same apartment, a different rent
- `oracle-date-contradiction` (pass, 2607 ms): The same offsite on a different date
- `oracle-phone-number-contradiction` (pass, 2647 ms): A person's phone number written two ways
- `oracle-same-subject-no-conflict` (pass, 2082 ms): Follow-up on a trip: a thread, not a contradiction
- `oracle-unrelated` (pass, 1418 ms): A new idea with unrelated neighbors
- `oracle-dossier-trait` (pass, 2632 ms): A lasting fact about a named person, with a related neighbor
- `oracle-updated-plan-not-contradiction` (pass, 2107 ms): A rescheduled dinner is an update, not a conflict
