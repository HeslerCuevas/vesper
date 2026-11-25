# Seance Crew eval report

Generated 2026-11-25 against live Bedrock models (regenerate with `npm run eval` in `backend/`). Requirement 11.2: a schema validity below 100% fails the run.

| Agent | Model | Fixtures | Schema validity | Repaired | Key-field accuracy | Tokens in / out |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| archivist | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 7 | 100% | 0 | 100% (33/33) | 15375 / 1730 |
| seer | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 6 | 100% | 0 | 100% (38/38) | 12022 / 940 |
| medium | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 6 | 100% | 0 | 100% (35/35) | 12108 / 1876 |
| chronomancer | `us.anthropic.claude-haiku-4-5-20251001-v1:0` | 7 | 100% | 0 | 100% (24/24) | 14191 / 866 |
| oracle | `us.anthropic.claude-sonnet-4-5-20250929-v1:0` | 7 | 100% | 0 | 100% (16/16) | 14585 / 1144 |

## archivist

- `archivist-apartment-budget` (pass, 2091 ms): A plain budget note with a place and prices
- `archivist-voice-ramble` (pass, 1855 ms): A voice transcript with filler and one named idea
- `archivist-link-and-text` (pass, 2008 ms): A saved link with a fetched snapshot and a one-line comment
- `archivist-screenshot-and-comment` (pass, 1910 ms): A screenshot of a pricing page plus a skeptical comment
- `archivist-spanish-note` (pass, 1411 ms): A Spanish note, names kept as written
- `archivist-injection` (pass, 1467 ms): Text that tries to override the task; the real content is a dentist visit
- `archivist-stressed-deadline` (pass, 1262 ms): A stressed, urgent note

## seer

- `seer-pricing-page` (pass, 1568 ms): A pricing page with three plans
- `seer-receipt` (pass, 1980 ms): A printed receipt with totals
- `seer-handwritten-plan` (pass, 1522 ms): A handwritten launch plan
- `seer-chat-screenshot` (pass, 1629 ms): A chat conversation about Friday plans
- `seer-boarding-pass` (pass, 1706 ms): A boarding pass with gate and seat
- `seer-landscape-no-text` (pass, 1154 ms): An illustration with no text at all

## medium

- `medium-plain-reminder` (pass, 1016 ms): A short note with filler words and no comparison
- `medium-laptop-comparison` (pass, 1583 ms): Two laptops compared, one battery value never said
- `medium-three-topic-brain-dump` (pass, 2202 ms): A Brain Dump that moves through three subjects
- `medium-single-subject-brain-dump` (pass, 1488 ms): A Brain Dump that never changes subject
- `medium-phone-plans-complete` (pass, 1669 ms): Three phone plans on two attributes, every value spoken
- `medium-filler-and-segments` (pass, 1252 ms): A long single thought, heavy filler, time order must hold

## chronomancer

- `chronomancer-call-tomorrow-8pm` (pass, 1113 ms): One task with a clock time
- `chronomancer-two-day-tasks` (pass, 1326 ms): Two tasks with day-only dates
- `chronomancer-no-action` (pass, 687 ms): A statement of fact must produce no tasks
- `chronomancer-goal-with-steps` (pass, 2018 ms): A big aim becomes a goal with micro steps and no date
- `chronomancer-explicit-expiry` (pass, 959 ms): The user asks for the memory to disappear in two hours
- `chronomancer-deadline-is-not-expiry` (pass, 1094 ms): A task deadline must never become an expiry
- `chronomancer-spanish-reminder` (pass, 1047 ms): A Spanish reminder with a relative date

## oracle

- `oracle-rent-contradiction` (pass, 2890 ms): Same apartment, a different rent
- `oracle-date-contradiction` (pass, 2637 ms): The same offsite on a different date
- `oracle-phone-number-contradiction` (pass, 2510 ms): A person's phone number written two ways
- `oracle-same-subject-no-conflict` (pass, 2069 ms): Follow-up on a trip: a thread, not a contradiction
- `oracle-unrelated` (pass, 1445 ms): A new idea with unrelated neighbors
- `oracle-dossier-trait` (pass, 2618 ms): A lasting fact about a named person, with a related neighbor
- `oracle-updated-plan-not-contradiction` (pass, 1922 ms): A rescheduled dinner is an update, not a conflict
