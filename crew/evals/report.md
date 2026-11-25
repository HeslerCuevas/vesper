# Seance Crew eval report

Generated 2026-11-25 against live Bedrock models (regenerate with `npm run eval` in `backend/`). Requirement 11.2: a schema validity below 100% fails the run.

| Agent | Model | Fixtures | Schema validity | Repaired | Key-field accuracy | Tokens in / out |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| archivist | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 7 | 100% | 0 | 100% (33/33) | 15676 / 1682 |
| seer | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 6 | 100% | 0 | 100% (38/38) | 12022 / 940 |
| medium | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 6 | 100% | 0 | 100% (35/35) | 12108 / 1876 |
| chronomancer | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 7 | 100% | 0 | 100% (24/24) | 14191 / 866 |
| oracle | `us.anthropic.claude-sonnet-4-5-20250929-v1:0` | 7 | 100% | 0 | 100% (16/16) | 14585 / 1139 |

## archivist

- `archivist-apartment-budget` (pass, 2525 ms): A plain budget note with a place and prices
- `archivist-voice-ramble` (pass, 2108 ms): A voice transcript with filler and one named idea
- `archivist-link-and-text` (pass, 2349 ms): A saved link with a fetched snapshot and a one-line comment
- `archivist-screenshot-and-comment` (pass, 1710 ms): A screenshot of a pricing page plus a skeptical comment
- `archivist-spanish-note` (pass, 1326 ms): A Spanish note, names kept as written
- `archivist-injection` (pass, 1471 ms): Text that tries to override the task; the real content is a dentist visit
- `archivist-stressed-deadline` (pass, 1393 ms): A stressed, urgent note

## seer

- `seer-pricing-page` (pass, 1621 ms): A pricing page with three plans
- `seer-receipt` (pass, 1938 ms): A printed receipt with totals
- `seer-handwritten-plan` (pass, 1577 ms): A handwritten launch plan
- `seer-chat-screenshot` (pass, 1645 ms): A chat conversation about Friday plans
- `seer-boarding-pass` (pass, 1726 ms): A boarding pass with gate and seat
- `seer-landscape-no-text` (pass, 1149 ms): An illustration with no text at all

## medium

- `medium-plain-reminder` (pass, 1026 ms): A short note with filler words and no comparison
- `medium-laptop-comparison` (pass, 1568 ms): Two laptops compared, one battery value never said
- `medium-three-topic-brain-dump` (pass, 2093 ms): A Brain Dump that moves through three subjects
- `medium-single-subject-brain-dump` (pass, 1450 ms): A Brain Dump that never changes subject
- `medium-phone-plans-complete` (pass, 1736 ms): Three phone plans on two attributes, every value spoken
- `medium-filler-and-segments` (pass, 1184 ms): A long single thought, heavy filler, time order must hold

## chronomancer

- `chronomancer-call-tomorrow-8pm` (pass, 1078 ms): One task with a clock time
- `chronomancer-two-day-tasks` (pass, 1314 ms): Two tasks with day-only dates
- `chronomancer-no-action` (pass, 736 ms): A statement of fact must produce no tasks
- `chronomancer-goal-with-steps` (pass, 1914 ms): A big aim becomes a goal with micro steps and no date
- `chronomancer-explicit-expiry` (pass, 924 ms): The user asks for the memory to disappear in two hours
- `chronomancer-deadline-is-not-expiry` (pass, 1093 ms): A task deadline must never become an expiry
- `chronomancer-spanish-reminder` (pass, 1123 ms): A Spanish reminder with a relative date

## oracle

- `oracle-rent-contradiction` (pass, 2886 ms): Same apartment, a different rent
- `oracle-date-contradiction` (pass, 2614 ms): The same offsite on a different date
- `oracle-phone-number-contradiction` (pass, 2604 ms): A person's phone number written two ways
- `oracle-same-subject-no-conflict` (pass, 2045 ms): Follow-up on a trip: a thread, not a contradiction
- `oracle-unrelated` (pass, 1420 ms): A new idea with unrelated neighbors
- `oracle-dossier-trait` (pass, 2332 ms): A lasting fact about a named person, with a related neighbor
- `oracle-updated-plan-not-contradiction` (pass, 1946 ms): A rescheduled dinner is an update, not a conflict
