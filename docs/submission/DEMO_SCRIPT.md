# Vesper demo video: script and shot list

Target length **2:40** (hard limit 3:00). English captions burned in. No music: the only audio
is Vesper's own synthesized whisper, chime and crackle, plus voice-over.

Record the live URL (https://d24xrmnynlk179.cloudfront.net) at 1440x900 for desktop and a real
Android phone (or 390x844 device mode) for the phone inserts. Start from a fresh browser
profile so the first-run welcome strip shows. Use the demo controls to advance the clock for
the fade and ember shots, so nothing is faked in editing.

Pre-roll checklist: sound toggle on, mic permission granted, Guest Vault reset, a sentence
with a deadline and a contradicting note ready to type (see the beats below).

| Time | Shot | On screen | Voice-over |
|---|---|---|---|
| 0:00-0:10 | Cold open | Black, then the vault fades in. Whisper sound. Title card "Vesper". | "You already capture everything. You just never see it again. Vesper is a memory vault that haunts you into remembering." |
| 0:10-0:30 | First run | Open the live URL. The welcome strip and suggestion chips appear over the seeded stream. Click a suggestion chip. | "No sign-up. It opens into a seeded vault with a welcome strip that tells you what to try first." |
| 0:30-0:55 | Text capture and digestion | Type "Dentist Friday 3pm, bring insurance card" into the capture bar and send. The card appears instantly, then headline, tags and a date chip fill in. A chime plays on Indexed. | "One bar. The card appears in under fifty milliseconds. A crew of agents fills in the headline, tags and dates in the background. If the backend is down, a local digester takes over." |
| 0:55-1:15 | Voice note | Hold to record 6 seconds ("Remind me the landlord said rent is due on the 5th"). Release. Show the recording timer, then the EVP waveform and the word-timestamped transcript in the drawer (drawer-open whisper). | "Hold to talk. Voice becomes a transcript with word timestamps, an EVP waveform, and tasks and dates pulled out for you." |
| 1:15-1:35 | Contradiction | Type "Rent is due on the 1st". Show the Phantom Double-Exposure: both cards linked, conflicting quotes side by side. | "Say something that disagrees with an older note, and Vesper shows both quotes together. It does not decide for you." |
| 1:35-2:00 | Fading, ember, ash | Use demo controls to jump the clock. An untouched card sinks into mist; hover to clear it with the lantern. A deadline card breathes as an ember. Set a short expiry on a card and let it dissolve to ash with the crackle. | "Forgotten notes fade into mist until you look at them. Deadlines glow like embers. Notes you mark as temporary burn to ash, and nothing without an expiry is ever deleted." |
| 2:00-2:15 | Search and Grimoire | Ask the planchette a question. It locks on and answers with citations. Cut to the Grimoire calendar: complete one task and snooze another; the chip on the card updates in the same frame. | "Search answers with citations. The Grimoire turns the dates it found into a calendar and to-dos, one tap each." |
| 2:15-2:30 | Astral Sea and Compile | Open the Astral Sea, zoom into a cluster, open the Serendipity bottle. Select three cards and press Compile; show the cited brief. | "The Astral Sea maps everything you have saved by meaning. Compile turns a handful of cards into a brief with sources." |
| 2:30-2:40 | Cross-platform and close | Split screen: the live web app and the Android app on a phone, same vault. End card with the URL and "Built with Kiro: 6 specs, 12 steering docs, 6 hooks, 5 agents, 10 property-tested invariants". | "Same vault on web and Android, accessible, reduced-motion aware, and built spec-first with Kiro. Try it at the link below." |

## Retakes and safety

- If the AI backend is slow on camera, record the capture twice and keep the take where the
  digest finishes; do not speed up the footage.
- Show real UI only. No third-party logos, no copyrighted music, no real personal data (the
  Guest Vault is fictional).
- Keep the clip under 180 s including the end card; export at 1080p and upload as public to
  YouTube with English captions.
- Before recording, run the `vesper-first-run-judge` agent once more against the live URL
  (open item in spec 06 task 4.5) and fix anything it finds that you agree with.

## Caption file

Burn in captions from the voice-over column. Keep each caption under two lines.
