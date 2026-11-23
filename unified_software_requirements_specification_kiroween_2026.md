---
document_type: Software Requirements Specification (SRS)
project_codename: Vesper (Working Title — Final Brand Name Configurable)
product_tagline: Zero-Friction Multi-Modal Capture Meets a Haunting, Self-Organizing Memory Vault
version: 1.0.0
status: Authoritative Source of Truth for Kiro & Kiro Crew
hackathon: Kiroween 2026
target_category: Costume Contest (Primary)
target_bonus_prizes:
  - Best Student Project
  - Best Kiro Crew App
  - Best Demo
  - Bonus Blog Prize
  - Social Blitz Prize
submission_deadline: 2026-12-04T14:00:00-08:00 (2:00 PM PT)
---

# Unified Software Requirements Specification (SRS)

> **Directive for Kiro & Kiro Crew:**  
> This document defines **what** must be built, **why** it matters to the user, and **how the user must experience every interaction**. It intentionally avoids locking down low-level implementation libraries or infrastructure vendors so that you (Kiro) can design the cleanest, fastest, most reliable technical architecture. However, **all behavioral requirements, UX guardrails, visual design tokens, functional spooky mechanics, explicit exclusions, and Kiroween 2026 compliance mandates in this document are non-negotiable.**

---

## 1. Executive Summary & Product Philosophy

### 1.1 The Core Problem
People capture fleeting thoughts, links, screenshots, receipts, and voice notes across five or more disconnected tools (WhatsApp self-chats, camera rolls, voice memos, browser tabs, sticky notes). They default to texting themselves on WhatsApp because traditional note-taking apps (Notion, Obsidian, Apple Notes) impose an **organization tax** at the moment of capture (folders, titles, tags, slow load times).

However, **capture is not retrieval**:
* Voice notes become unsearchable audio blobs.
* Screenshots become unsearchable pixels buried in photo libraries.
* Links rot behind dead URLs or paywalls with no context on *why* they were saved.
* Hidden commitments inside notes (*"cancel trial before Friday"*, *"reply to Carlos next week"*) disappear into chat history and never reach a calendar or to-do list.

### 1.2 The Product Vision
**Vesper** is a zero-friction, multi-modal personal memory vault that feels as fast as texting yourself on WhatsApp, organizes itself completely behind the scenes into uniform retro **Index Cards**, extracts actionable dates and tasks into a living **Calendar & To-Do Hub**, and presents the entire archive through an unforgettable, polished **"Victorian Séance Desk meets Linear"** interface where every spooky visual mechanic directly enhances cognitive clarity and utility.

### 1.3 The Three Pillars Combined Into One Cohesive Experience
1. **Universal Self-Chat Capture ("Message Yourself" Speed):** One single doorway accepts text, voice, images/screenshots, URLs, files, and combined drops in under $3\text{ seconds}$.
2. **Retro Index Card Structure:** Behind the scenes, chaotic multi-modal inputs are silently digested into clean, uniform, scannable archival Index Cards—eliminating format silos.
3. **Functional Haunting Interface (Costume Contest Core):** Stale clutter fades into animated ectoplasmic mist; searching summons a brass planchette and glowing astral threads linking related memories; deadlines glow like embers; expired temporary notes burn into rising ash particles.

### 1.4 The Golden UX Rule & Non-Negotiable Guardrails
**Golden Rule:** *Zero organizational work for the human; $100\%$ of structuring, indexing, linking, and scheduling extraction is performed silently by the system.*

| Guardrail ID | Strict Anti-Requirement (What the App Must NEVER Do) |
| :--- | :--- |
| **GR-01** | **NEVER** require folders, titles, categories, or tags at capture time. |
| **GR-02** | **NEVER** interrupt capture flow with modal confirmation dialogs or blocking AI loading spinners. |
| **GR-03** | **NEVER** automatically delete permanent user notes. Stale cards only fade visually into mist and snap back to $100\%$ clarity on hover or search. *(Exception: Notes explicitly given a Smart Expiry / Self-Destruct rule by the user.)* |
| **GR-04** | **NEVER** discard or degrade original raw media. Users must always be able to replay the original voice audio, open the full-resolution screenshot, or visit the original URL in one click. |
| **GR-05** | **NEVER** sacrifice text readability for spooky aesthetics. Typography and primary content must meet WCAG AA high-contrast standards; haunting mechanics live in margins, backgrounds, borders, transitions, and overlays. |
| **GR-06** | **NEVER** force rigid manual entry into the Calendar or To-Do screens. Every extracted task/date must support one-tap dismiss, snooze, or reschedule. |

---

## 2. Target Users & Context of Use

### 2.1 Primary Personas
1. **The Scattered Everyday Capturer (Primary User):** Currently texts themselves on WhatsApp, screenshots flyers/receipts, records quick voice rants while walking, and forgets $80\%$ of what they saved within a week. Wants effortless dumping and instant human-memory recall.
2. **The Busy Student / Builder:** Juggles lectures, project links, random midnight ideas, deadlines, and people they meet. Needs scattered ideas automatically tied to people, dates, and small next steps.
3. **The Kiroween 2026 Judge (Evaluation Persona):** Opens the live web URL for $2\text{--}5\text{ minutes}$ (and watches a $< 3\text{-minute}$ YouTube demo). Must experience the "aha!" magic within the first $15\text{ seconds}$ without friction.

### 2.2 Judge-Ready First-Run Experience (Demo Requirement)
* **REQ-DEMO-01:** The live deployed application **must** include an instant, frictionless **Pre-Seeded Demo Vault** (or one-click "Enter Guest Vault" mode) containing rich, realistic sample memories spanning different dates (today, $3\text{ days}$ ago, $3\text{ weeks}$ ago, $6\text{ months}$ ago) and formats (voice notes, screenshots, links, text notes, people mentions, a deliberate contradiction pair, upcoming deadlines, and a short expiring note).
* **REQ-DEMO-02:** Judges must be able to immediately test dropping new captures, running fuzzy/mood/color searches, inspecting the Astral Sea map, checking the Calendar/To-Dos, and watching mist/ember/ash animations without mandatory account registration barriers. If authentication is implemented, a single-click Demo Login button **and** clear test credentials must be provided.

---

## 3. Core 6-Phase User Experience & Functional Requirements

---

### Phase 1: Zero-Friction Capture Experience (`REQ-CAP`)
*Goal: From sudden thought to safely saved memory in under $3\text{ seconds}$.*

* **REQ-CAP-01 (Single Doorway Input Bar):** The workspace shall feature one persistent, always-accessible universal capture bar (anchored like a messaging composer) with **no** separate "New Text Note / New Voice Memo / New Bookmark" mode selectors. It natively accepts:
  * Typed or pasted plain text / Markdown snippets.
  * One or multiple pasted URLs.
  * Dragged-and-dropped, pasted (`Ctrl/Cmd+V`), or uploaded images/screenshots/PDFs.
  * One-click / hold-to-record microphone voice capture directly in the browser.
* **REQ-CAP-02 (Optimistic Zero-Spinner UI):** The exact moment the user submits a capture (hits `Enter`, clicks Send, or releases the mic), a new Index Card shall render in the stream in $< 50\text{ ms}$ displaying the raw input alongside a subtle non-blocking *"Divining..."* shimmer badge while background AI digestion runs asynchronously.
* **REQ-CAP-03 (Multi-Modal Combo Drops):** Users shall be able to attach multiple modalities in a single drop (e.g., drop a screenshot **plus** a 5-word typed caption **or** a 6-second voice explanation like *"Use this layout for my landing page"*). The system shall store and index the bundle as **one unified memory card**, not separate disconnected items.
* **REQ-CAP-04 (Location & Weather Stamping — *Selected Innovation #1*):**
  * Upon capture (with graceful user permission and non-blocking fallback if denied), the system shall silently record the user's approximate location name (e.g., neighborhood/city), local weather condition (e.g., rain, clear, overcast), temperature, and local timestamp/day-of-week.
  * These stamps appear subtly in monospace metadata on the card (e.g., `SANTO DOMINGO · 27°C · RAIN · TUE 21:14`) and become fully searchable context anchors (e.g., *"that restaurant I saved while it was raining"*).
* **REQ-CAP-05 ("Brain Dump" Continuous Stream Mode — *Selected Innovation #2*):**
  * Users shall have a toggleable **"Brain Dump"** recording mode allowing continuous multi-minute voice rambling across multiple unrelated topics.
  * Upon stopping the recording, the background pipeline shall transcribe the full audio, detect semantic topic boundaries, and automatically slice the single stream into $N$ distinct, categorized Index Cards—each linked to its exact start/end timestamp slice of the original master audio recording.
* **REQ-CAP-06 (Voice-to-Structured-Table — *Selected Innovation #3*):**
  * When a voice note (or messy text drop) compares multiple options, items, specs, or prices (e.g., comparing 3 apartments, 3 laptops, or event venues), the digestion pipeline shall automatically detect the comparative intent and render a clean, scannable **Comparison Table** directly inside the Index Card alongside the raw transcript and playable audio.

---

### Phase 2: Silent Background AI Digestion (`REQ-DIG`)
*Goal: Transform raw, unsearchable media into deeply structured, retrievable knowledge without bothering the user.*

* **REQ-DIG-01 (Voice Transcription & Timestamp Alignment):** Every voice capture shall be transcribed into clean, punctuated text with word-level or segment-level timestamps preserved so search hits can jump straight to the exact second in playback.
* **REQ-DIG-02 (Screenshot OCR + Visual/Color/Layout Indexing):** Every uploaded image or screenshot shall undergo:
  1. Full text extraction (OCR) making every visible word searchable.
  2. A concise 1–2 sentence semantic visual description (e.g., *"Dark-mode SaaS pricing table with three columns and a highlighted green CTA button"*).
  3. Structured extraction of **dominant visual color palette** (hex codes + human color names like `"dark purple"`, `"emerald green"`) and **layout/visual elements** (e.g., `"chart on the right"`, `"receipt"`, `"event flyer"`, `"UI mockup"`) to power Visual Color & Layout Search.
* **REQ-DIG-03 (Link Archiving & Summarization):** Any captured URL shall be fetched asynchronously in the background to extract page title, favicon/preview image, clean readable text snapshot, and a 2–3 bullet summary—ensuring the memory stays valuable even if the original webpage later goes offline or behind a paywall.
* **REQ-DIG-04 (Invisible Metadata & Sentiment Extraction):** Without asking the user to confirm or edit, the AI pipeline shall automatically generate and attach to every card:
  * A crisp, editorial **auto-generated headline** (3–7 words).
  * **Auto-inferred topic tags** (2–5 semantic tags).
  * **Named entities** (People, Places, Organizations, Books, Tools, Prices).
  * **Emotional Mood & Vibe profile** (e.g., *inspired, stressed, excited, skeptical, funny, urgent, reflective*) to power Mood & Vibe Search.
  * **Actionable commitments & temporal anchors** (To-Dos, Reminders, Deadlines, Smart Expiry rules).
* **REQ-DIG-05 (Graceful Failure & Retry):** If external AI/fetching services fail or time out during digestion, the raw capture must remain $100\%$ intact and readable with a subtle non-intrusive retry icon; the app must never crash or lose user input.

---

### Phase 3: Browsing, Uniform Index Cards & Triage (`REQ-BRW`)
*Goal: A calm, scannable archival desk that never turns into a chaotic graveyard.*

* **REQ-BRW-01 (Uniform Retro Index Card Anatomy):** Every memory—regardless of whether it started as a voice memo, blurry receipt, link, or combo drop—shall render as a clean, consistent **Archival Index Card** displaying:
  * Auto-generated editorial serif headline.
  * Concise 2-line preview (or structured Comparison Table / visual thumbnail if applicable).
  * Modality badge(s) (`VOICE`, `IMAGE`, `LINK`, `TEXT`, `COMBO`, `TABLE`).
  * Subtle monospace context stamp (relative time, location, weather).
  * Interactive inline action chips (if tasks, dates, or expiry timers were detected).
* **REQ-BRW-02 (Card Inspection Drawer / Detail View):** Clicking any card smoothly opens an inspection view revealing:
  * Full raw text, full transcript with interactive **EVP Waveform** player, full-resolution image viewer, or archived link summary.
  * Editable inline tags/headline (optional override—never required).
  * **Connected Memories** section showing automatically linked cards across formats.
  * Any **Contradiction Alerts** or **People Dossiers** tied to the card.
* **REQ-BRW-03 (Zero-Effort Action Chips):** When a card contains an extracted task or date (e.g., *"Cancel Adobe trial before Friday"*), a subtle one-click chip appears directly on the card (`[✓ Mark Done]`, `[📅 Fri Nov 27]`, `[Dismiss]`). Completing it here synchronizes immediately with the Time & Tasks Hub.
* **REQ-BRW-04 (Smart Expiry & Self-Destruct Rules — *Selected Innovation #4*):**
  * Users can state temporary intent naturally inside any capture (e.g., *"Save this Wi-Fi password for 24 hours"*, *"Parking spot level 3B — delete tomorrow"*, *"2FA code expires in 2 hours"*) or apply a quick expiry timer preset (`2h`, `24h`, `7d`) on a card.
  * Expiring cards stay visually prioritized/pinned near the top with a live countdown and ember border glow.
  * When the timer reaches $0$, the card executes the **Ash Dissolve** animation and permanently removes itself from active storage automatically.
* **REQ-BRW-05 (Pin / Preserve Override):** Users can pin any card with one click to make it immune to Mist Decay so evergreen reference notes stay permanently crisp.

---

### Phase 4: Human-Memory Retrieval & Recall (`REQ-RET`)
*Goal: Find anything saved weeks or months ago using the fuzzy way human memory actually works.*

* **REQ-RET-01 (Unified Natural-Language & Hybrid Search Bar):** A single primary search input (also summonable globally via `Cmd/Ctrl + K`) shall combine semantic vector similarity, full-text keyword matching, OCR text, transcripts, and structured metadata filters.
* **REQ-RET-02 (Human-Memory Query Patterns):** The retrieval engine must accurately resolve fuzzy multi-dimensional queries such as:
  * *By description + time:* `"that receipt I saved last Tuesday"`
  * *By context stamp:* `"notes I took at the gym while it was raining"`
  * *By rough concept:* `"ideas about pricing models"`
  * *By format + entity:* `"voice notes mentioning Carlos"`
* **REQ-RET-03 (Mood & Vibe Search — *Selected Innovation #5*):**
  * Users shall be able to search or filter by emotional tone or mental state—either via natural queries (*"things that inspired me"*, *"funny stuff I saved"*, *"rants when I was stressed"*) or quick one-click vibe filter chips.
* **REQ-RET-04 (Visual Color & Layout Search — *Selected Innovation #6*):**
  * Users shall be able to search visual captures by what they *looked like* rather than exact text (e.g., *"that dark purple website"*, *"the screenshot with a green chart on the right"*, *"blue mobile app menu"*), matching against extracted color palettes and layout metadata.
* **REQ-RET-05 (Instant Highlighting & Audio Timestamp Jump-To):**
  * Search results shall highlight the **exact matching snippet** inside the card preview.
  * If the match occurs inside a voice note or Brain Dump, clicking the highlighted snippet immediately opens the card and begins audio playback at the **exact matching timestamp** ($\pm 1\text{ second}$).
* **REQ-RET-06 (Synthesized Cross-Capture Answers with Citations):**
  * When a user types a question spanning multiple captures (e.g., *"What are all the restaurant recommendations I saved this month?"*), the top of the results area shall display a crisp, synthesized bulleted answer card where every statement includes **clickable citation badges** (`[1]`, `[2]`) linking directly to the original Index Cards.

---

### Phase 5: Synthesis, Connections & Discovery (`REQ-SYN`)
*Goal: Connect dots across time and turn scattered sparks into usable output.*

* **REQ-SYN-01 (Automatic "Thread" Connections):**
  * Upon digestion of every new card, the system shall compute semantic and entity similarity against existing cards and automatically establish bidirectional **Memory Threads** linking related captures across different dates and formats (e.g., linking today's voice note to a screenshot saved two weeks ago).
* **REQ-SYN-02 (One-Click "Compile" Into Actionable Output):**
  * Users shall be able to multi-select 2 or more cards (or an entire connected thread) and click **"Compile"** to transform those scattered notes, links, and transcripts into a clean, structured Markdown **Outline**, **Checklist**, or **Executive Summary** with one-click copy/export.
* **REQ-SYN-03 ("Contradiction Detector" — *Selected Innovation #7*):**
  * When a newly digested capture expresses an opinion, preference, plan, or decision that directly conflicts with an earlier saved card (e.g., *"I hate Framework X"* saved 3 months ago vs. *"Let's build our project in Framework X"* saved today), the system shall flag the contradiction non-intrusively via the **Phantom Double-Exposure** visual mechanic, allowing the user to view both statements side-by-side and dismiss or resolve the tension.
* **REQ-SYN-04 (Spatial "Memory Map" View — *Selected Innovation #8*):**
  * Users shall be able to switch seamlessly between the standard **Index Card Stream** and an interactive 2D **Spatial Memory Map ("The Astral Sea")**.
  * The canvas shall automatically cluster cards into spatial topic islands, draw glowing connection threads between linked memories, support pan/zoom/search-focus, and display **People Dossiers** as distinct interactive nodes.
* **REQ-SYN-05 (People Dossier Builder — *Selected Innovation #9*):**
  * Whenever a specific person's name is mentioned across 2 or more captures (or explicitly detected as a meaningful personal contact), the system shall automatically generate and continuously update a private **People Dossier** card aggregating everything known about them (e.g., preferences, shared recommendations, open to-dos involving them, and a chronological feed of every card mentioning them).
* **REQ-SYN-06 ("Serendipity" Daily Shuffle — *Selected Innovation #10*):**
  * Once per day (with a manual "Shuffle Again" button for demoing), the dashboard shall feature a dedicated subtle **Serendipity Pairing** card that surfaces 1 older/forgotten memory alongside 1 recent capture that shares a surprising thematic or conceptual connection, accompanied by a 1-sentence explanation of the hidden link.

---

### Phase 6: Action, Time & Notifications Hub (`REQ-ACT`)
*Goal: Close the loop between passive notes and real-world action with zero manual task entry.*

* **REQ-ACT-01 (Silent Intent & Temporal Extraction):**
  * During Phase 2 digestion, the AI shall detect actionable commitments (*"I need to..."*, *"Remember to..."*, *"Buy..."*, *"Follow up with..."*) and temporal anchors (explicit dates like `"Dec 4"`, relative phrases like `"next Tuesday"` resolved relative to the capture timestamp, and dates extracted via OCR from event flyers or bills).
* **REQ-ACT-02 (Unified "Temporal Grimoire" — Calendar, Reminders & To-Dos Screen):**
  * A dedicated primary navigation view combining:
    1. **Smart Calendar View (Month / Week):** Auto-populated with every extracted deadline, event, and scheduled micro-step. Clicking any date reveals the events paired directly with their **original source Index Card** (e.g., clicking Friday displays *"Concert at 8 PM"* right beside the flyer screenshot).
    2. **Living To-Do & Reminder Stream:** Clean checkable task list grouped into **Today**, **Upcoming**, and **Someday**, with bi-directional state sync to the originating Index Card's action chips.
    3. **One-Tap Override Controls:** Every auto-extracted task or event supports instant one-tap **Complete**, **Snooze** (`+1 day`, `+1 week`), **Reschedule**, or **Dismiss ("Not a Task")**.
* **REQ-ACT-03 (Anti-Procrastination "Micro-Step" Splitter — *Selected Innovation #11*):**
  * When a capture or extracted to-do represents a large, vague, or intimidating goal (e.g., *"Build my portfolio website"* or *"Study for algorithms final"*), the system shall detect the high scope and offer a one-click (or automatic) **"Split into Micro-Steps"** expansion.
  * The engine breaks the goal into $3\text{--}5$ concrete, low-friction **10-minute starter actions** and automatically proposes/places them onto open slots in the user's Smart Calendar.
* **REQ-ACT-04 (Context-Rich Notifications & Resurfacing System):**
  * The app shall include an in-app **Notification Bell / Center** plus optional browser Web Notifications API support (respecting browser permissions).
  * **Memory-Attached Alerts:** Every reminder or deadline notification must include the **1-sentence AI context + direct jump link to the originating capture** (e.g., *"Due Tomorrow: Cancel Adobe trial — extracted from your screenshot on Nov 18"*).
  * **Smart Resurfacing Nudges:** Low-frequency, non-spammy "Memory Echo" digests (e.g., *"You saved 3 links about UI design this week—want to review or compile them?"*).
  * **Demo Trigger Support:** For testing and hackathon evaluation, include a clean settings/demo control allowing judges to preview an immediate memory-attached notification and watch an expiring card trigger its countdown.

---

## 4. Explicit Scope Exclusions (Out of Scope)

To protect build velocity, code quality, and hackathon focus before the December 4 deadline, Kiro **shall NOT implement** the following explicitly excluded concepts:
1. ~~Screen-Region / Global OS Clipboard Listener (`Ctrl+C, Ctrl+C`)~~ — Excluded.
2. ~~Video & Podcast Timestamp Clipper (YouTube/TikTok scraping)~~ — Excluded.
3. ~~Forward-by-Email / External Telegram Bot Bridge~~ — Excluded.
4. ~~Conversational "Interrogate Your Vault" Multi-Turn Chatbot~~ — Excluded *(single-shot synthesized search answers in `REQ-RET-06` ARE included; multi-turn chat interface is NOT).*
5. ~~Price-Drop & Ticket Availability Web Watcher~~ — Excluded.
6. ~~"Ghostwriter in Your Voice" Essay/Email Generator~~ — Excluded *(structured "Compile" outline/checklist/summary in `REQ-SYN-02` IS included).*
7. ~~Duplicate & Evolution Master-Card Merger~~ — Excluded.

---

## 5. Costume Contest Design System & Functional Spooky Mechanics

*Category Directive: "Build any app but show us a haunting user interface that's polished and unforgettable. Bring in spooky design elements that enhance your app's function."*

### 5.1 Aesthetic North Star: "Linear Meets a Victorian Séance Desk"
* **No cheesy Halloween clichés:** Zero cartoon pumpkins, zero Comic Sans/dripping-blood fonts, zero eye-straining neon orange-and-purple clutter.
* **Tactile Archival Elegance:** Every surface should feel like smoked glass, obsidian stone, aged archival index stock, brass instruments, and faint bioluminescent ink.

### 5.2 Exact Visual Design Tokens

| Token Role | Hex / Value | Usage |
| :--- | :--- | :--- |
| **Canvas Background** | `#0A0B0E` + subtle $2\%$ SVG film/stone noise | Primary dark backdrop giving physical depth |
| **Card Surface (Smoked Glass)** | `#13151C` (`backdrop-filter: blur(12px)`) | Index cards, side panels, drawers |
| **Elevated Surface** | `#1B1E28` | Hover states, Command Palette, popovers |
| **Hairline Border** | `rgba(255, 255, 255, 0.08)` | Crisp structural boundaries |
| **Primary Text (Aged Parchment)** | `#EDE9E0` | Headlines, primary body copy (high contrast) |
| **Secondary Text (Silver Ash)** | `#9A98A6` | Previews, metadata, captions |
| **Accent 1 — Astral Teal** | `#2DD4BF` | AI connections, astral threads, EVP waveforms, planchette lock |
| **Accent 2 — Candlelit Amber** | `#F59E0B` | Active focus lantern, upcoming deadlines, pinned highlights |
| **Accent 3 — Cursed Crimson** | `#EF4444` | Imminent expiry ($< 2\text{h}$), overdue tasks, contradiction glitches |

### 5.3 Typography Hierarchy
* **Editorial Card Headlines & Section Titles:** Refined serif (*Newsreader* or *Instrument Serif*) — lends archival gravitas.
* **Body Copy, Previews & UI Controls:** Clean geometric sans-serif (*Inter*) — guarantees effortless legibility.
* **Metadata Stamps, Timestamps, Weather & Coordinates:** Crisp monospace (*JetBrains Mono*) — evokes tactile catalog cards and field instruments.

### 5.4 The 6 Functional Spooky Mechanics (`REQ-SPK`)
Every single spooky visual effect must serve a direct functional UX purpose and run smoothly at $60\text{ FPS}$ using deterministic CSS shaders/transitions and lightweight HTML5 Canvas/SVG (never heavy blocking WebGL assets):

1. **REQ-SPK-01 — The Mists of Forgetfulness (Visual Clutter & Decay Management):**
   * *Behavior:* Cards decay visually along a continuous freshness curve based on `days_since_last_interaction` (unless Pinned). Fresh cards ($0\text{--}3\text{ days}$) render at $100\%$ crisp contrast. Aging cards ($4\text{--}14\text{ days}$) gradually acquire subtle frost/cobweb SVG corner filaments and sink softly into a drifting low-opacity ectoplasmic mist veil ($65\%\text{--}45\%$ visual prominence).
   * *Functional Payoff:* Eliminates cognitive overload automatically without deleting data.
   * *Lantern Cursor Interaction:* Moving the pointer over misted cards casts a soft, warm radial **lantern light** (`#F59E0B` low-opacity glow) that instantaneously burns away the fog and restores full $100\%$ readability on hover.
2. **REQ-SPK-02 — The Séance Planchette & Astral Threads (Visual Search & Synthesis):**
   * *Behavior:* Executing a search smoothly animates a translucent **brass-and-glass planchette reticle** across the viewport to lock onto top-matching cards, while glowing bioluminescent teal **astral SVG threads** connect cards that share semantic links or citations in the synthesized answer.
   * *Functional Payoff:* Replaces flat search lists with immediate visual comprehension of how scattered memories connect across formats and time.
3. **REQ-SPK-03 — Cursed Embers & Ash Dissolve (Urgency & Ephemeral Cleanup):**
   * *Behavior:* Cards with approaching calendar deadlines or active **Smart Expiry** timers emit a slow, rhythmic breathing **ember border glow** shifting from calm candlelit amber (`#F59E0B`) to urgent crimson (`#EF4444`) as the deadline approaches. When a Smart Expiry countdown hits zero, the card visibly **dissolves into rising glowing ash particles** on a lightweight canvas overlay before unmounting.
   * *Functional Payoff:* Provides calm peripheral urgency awareness and satisfying visual confirmation of automatic ephemeral cleanup.
4. **REQ-SPK-04 — Phantom Double-Exposure (Contradiction Detector):**
   * *Behavior:* Cards flagged by the Contradiction Detector display a subtle, non-jarring **spectral double-exposure offset / chromatic edge whisper** on a corner badge. Hovering or clicking reveals the conflicting earlier note drifting like a translucent ghost card beside the current thought.
   * *Functional Payoff:* Highlights evolving beliefs and blind spots without obstructing primary reading.
5. **REQ-SPK-05 — EVP Spirit-Box Waveforms (Voice Notes & Brain Dump Slicing):**
   * *Behavior:* All audio captures render as phosphor-glowing **EVP (Electronic Voice Phenomenon) oscilloscope waveforms**. Multi-topic **Brain Dump** recordings display glowing vertical rune-like **fracture lines** marking exact AI-detected topic splits; clicking any segment plays from that exact second.
   * *Functional Payoff:* Turns opaque audio blobs into visually scannable, directly jumpable media.
6. **REQ-SPK-06 — The Astral Sea (Spatial Memory Map & Serendipity Bottle):**
   * *Behavior:* Switching to the 2D Spatial Memory Map renders the user's entire archive as a dark **star-chart / spirit ocean**. Topic clusters form gently pulsing constellations/islands, People Dossiers appear as **wax-sealed archival portraits**, and the **Serendipity Daily Shuffle** resurfaces a forgotten card from the deep fog like a glowing message drifting ashore.
   * *Functional Payoff:* Leverages spatial memory for intuitive exploration and creative rediscovery.

### 5.5 Production Polish & Micro-Interactions (`REQ-POL`)
* **REQ-POL-01 (Procedural Web Audio Micro-Sounds):** Synthesize subtle, zero-asset procedural acoustic feedback via the native Web Audio API (no external copyrighted audio files):
  * Soft paper/parchment whisper on card inspection.
  * Faint resonant crystal chime when silent AI digestion completes (`Divining...` $\rightarrow$ `Indexed`).
  * Quiet ember crackle / match-strike hiss when an expiring note dissolves into ash.
  * **Mandatory Mute Toggle:** Prominent, persistent one-click Audio On/Off toggle in the header (muted or ultra-subtle by default according to browser autoplay policy, unlocking cleanly on first user interaction).
* **REQ-POL-02 ("Summon" Command Palette — `Cmd/Ctrl + K`):** Instant keyboard-driven modal to search memories, jump between views (**Capture Stream**, **Temporal Grimoire**, **Astral Sea Map**, **People Dossiers**), toggle Vibe/Color filters, or trigger a quick capture.
* **REQ-POL-03 (Reduced Motion Accessibility):** Respect `prefers-reduced-motion` and provide a clean toggle to tone down mist/particle animations while preserving all functional visual states.

---

## 6. Conceptual Data Architecture & System Contracts

*(High-level behavioral schemas — Kiro is free to choose the optimal database, vector store, state management, and backend/edge framework.)*

### 6.1 Core Domain Entities
1. **`MemoryCard`**
   * `id`, `createdAt`, `lastInteractedAt`, `isPinned`
   * `rawInputs[]`: preserved original payloads (`text`, `audioUrl + duration`, `imageUrl`, `sourceUrl`)
   * `digestionStatus`: `'divining' | 'indexed' | 'failed'`
   * `headline`, `summary`, `transcriptSegments[]` (`{ text, startSec, endSec }`), `ocrText`, `visualDescription`
   * `structuredTable`: optional `{ headers: string[], rows: string[][] }` (Voice-to-Structured-Table)
   * `visualMetadata`: `{ dominantColors: string[], hexPalette: string[], layoutTags: string[] }`
   * `contextStamp`: `{ locationName?, weatherCondition?, tempC?, dayOfWeek, timeOfDay }`
   * `moodProfile`: `{ primaryVibe: string, tags: string[] }`
   * `topicTags[]`, `entities[]`, `embeddingVector[]`
   * `expiresAt?`: optional ISO timestamp for Smart Expiry Self-Destruct
   * `brainDumpParentId?`: links sliced cards back to a continuous Brain Dump master recording
2. **`MemoryThread` (Relationship Edge)**
   * `sourceCardId`, `targetCardId`, `relationshipType`: `'semantic_link' | 'contradiction' | 'serendipity'`, `explanation`, `confidenceScore`
3. **`ActionItem` (Unified Calendar / To-Do / Reminder)**
   * `id`, `sourceCardId`, `title`, `contextSnippet`, `dueDate?`, `status`: `'open' | 'completed' | 'dismissed' | 'snoozed'`
   * `isGoal`: boolean, `microSteps[]`: `{ id, title, estimatedMinutes: 10, scheduledSlot?, completed: boolean }`
4. **`PersonDossier`**
   * `id`, `name`, `aliases[]`, `aggregatedTraits[]`, `mentionedInCardIds[]`, `openActionItemIds[]`, `lastUpdatedAt`
5. **`NotificationEvent`**
   * `id`, `type`: `'deadline' | 'expiry_warning' | 'serendipity' | 'resurface_digest'`, `title`, `contextLine`, `sourceCardId`, `scheduledFor`, `read`

---

## 7. Non-Functional Requirements (`NFR`)

| ID | Category | Requirement |
| :--- | :--- | :--- |
| **NFR-01** | **Capture Latency** | Optimistic card insertion must complete in $< 50\text{ ms}$ from user action; UI must never freeze during upload or AI digestion. |
| **NFR-02** | **Search Responsiveness** | Hybrid search results and planchette lock-on must return initial matches in $< 400\text{ ms}$ for vaults up to $1,000$ cards. |
| **NFR-03** | **Rendering Performance** | Mist overlays, ember borders, ash particles, and the 2D Astral Sea map must maintain $\ge 55\text{ FPS}$ on standard student laptops without GPU fan spin-up. |
| **NFR-04** | **Resilience & Offline/API Fallback** | If an AI API key is rate-limited or offline during judging, the app must gracefully fall back to deterministic local extraction (regex dates/URLs, local fuzzy search, mock/cached digestion for demo items) rather than displaying broken error screens. |
| **NFR-05** | **Responsive Layout** | Must look ultra-polished on desktop ($1280\times 720$ and $1440\times 900$ for demo recording & judging) and remain cleanly usable on mobile/tablet viewports. |
| **NFR-06** | **Security & Privacy** | No hardcoded secrets or API keys in the public GitHub repository; all keys injected via `.env.example` / environment variables; safe HTML sanitization for archived web links and user text. |
| **NFR-07** | **Zero Copyright Infringement** | All fonts, icons, UI textures, sample demo images, and procedural Web Audio sounds must be original, permissively licensed (MIT/Apache/OFL/CC0), or procedurally synthesized—zero third-party copyrighted music or trademarks. |

---

## 8. Kiroween 2026 Hackathon Compliance & Kiro Execution Strategy

> **CRITICAL:** This section encodes the official **Kiroween 2026 Official Rules** and **Judging Criteria** so that Kiro structures the repository, workflow, tests, and documentation for maximum score and zero disqualification risk.

### 8.1 Hard Compliance Rules (Disqualification Prevention)
* **HACK-01 (Timeline & Originality):** Brand-new project created strictly during the Submission Period (**October 30, 2026 9:00 AM PT – December 4, 2026 2:00 PM PT**). Hard deadline: **Friday, December 4, 2026 at 2:00 PM PT** (no extensions).
* **HACK-02 (Public GitHub Repository):** Hosted strictly on **GitHub** (NOT GitLab or Bitbucket), set to **Public**, containing all source code, assets, `.env.example`, and clear setup/run instructions in `README.md`.
* **HACK-03 (Open-Source License):** Must include a standard open-source `LICENSE` file (e.g., **MIT License**) at the repo root so GitHub automatically detects and displays it in the repository **About** section.
* **HACK-04 (Mandatory `/.kiro` Directory):** The repository root **MUST** contain a populated, authentic `/.kiro` directory showcasing active usage of **specs**, **hooks**, **steering docs**, **custom agents**, and **MCP configurations**. **NEVER** add `/.kiro` or any of its subdirectories to `.gitignore`.
* **HACK-05 (Live Working URL):** Must be deployed to a publicly accessible URL that runs reliably and free of charge throughout the entire Judging Period (**December 16, 2026 – January 29, 2027**).
* **HACK-06 (English Language):** All UI copy, documentation, demo video narration/captions, and submission write-ups must be in English.
* **HACK-07 (Demo Video):** Public YouTube video strictly **under 3 minutes ($< 180\text{ seconds}$)** showing the real working app end-to-end on its intended platform, with zero unlicensed copyrighted music or trademarks.

### 8.2 Target Category & Stackable Bonus Prizes
An eligible project can win **1 Overall Prize OR 1 Category Prize**, PLUS **any number of Bonus Prizes**:

1. **Primary Category:** **Costume Contest** (\$5,000 Category Prize; also eligible for \$30k / \$20k / \$10k Overall Prizes).
2. **Bonus — Best Student Project** (\$1,500 + 1-Year Kiro Pro Max): Solo student developer (submit LinkedIn, student email, year/degree, school name; keep enrollment proof ready).
3. **Bonus — Best Kiro Crew App** (\$1,000):
   * *Rule Note:* Official rules specify providing a **separate public GitHub repository URL** (under the same GitHub account as the overall submission) for the Kiro Crew app with a write-up of its features and functionality.
   * *Strategy:* Architect our multi-agent background digestion & intelligence pipeline (e.g., *Archivist/Transcriber Agent*, *Visual/OCR & Color Agent*, *Temporal/Task & Micro-Step Agent*, *Oracle/Contradiction & Thread Weaver Agent*) cleanly as a dedicated, reusable **Kiro Crew App** that powers Vesper, documented and publishable cleanly to meet the Best Kiro Crew App repo rule!
4. **Bonus — Best Demo** (\$1,000): Automatic consideration based on top Presentation score & top $10\%$ overall score.
5. **Bonus — Bonus Blog Prize** (2,000 bonus Kiro credits): Publish a public blog post on a third-party platform (e.g., Dev.to, Hashnode, Medium) during the submission period explicitly mentioning it is written as part of the **Kiroween 2026 hackathon**.
6. **Bonus — Social Blitz Prize** (3-month Kiro Pro+): Publish a public social post during the submission period starting **at the very beginning** with `#KiroweenHackathon26`, sharing original insights on Kiro + visual assets of the app.

### 8.3 Judging Criteria Optimization Matrix ($5 \times 20\% = 100\%$)

| Criterion | Weight | How Vesper Scores $10/10$ |
| :--- | :---: | :--- |
| **Potential Impact** | $20\%$ | Solves the universal "WhatsApp self-chat & scattered screenshots" pain point with zero friction and an actionable Calendar/To-Do loop people genuinely want to use daily. |
| **Technological Implementation** | $20\%$ | Deep, intentional showcase of the full Kiro stack: Spec-Driven Development, Steering Docs, Agent Hooks, Custom Agents / Kiro Crew, MCP integration, and Property-Based Testing (PBT) proving invariants. |
| **Design** | $20\%$ | Cohesive, commercial-grade "Victorian Séance Desk meets Linear" UI where every haunting effect (Mist Decay, Planchette, Embers, Ash Dissolve, EVP Waves, Astral Sea) serves a real UX function. |
| **Innovation / Idea** | $20\%$ | Combines 3 distinct paradigms (Self-Chat + Retro Index Cards + Decay Archive) with unique recall mechanics (Mood/Vibe Search, Color/Layout Search, Contradiction Detector, Brain Dump Slicing, Micro-Step Splitting). |
| **Presentation** | $20\%$ | Pre-seeded demo vault + sub-3-minute YouTube video demonstrating instant capture $\rightarrow$ silent digestion $\rightarrow$ spooky recall $\rightarrow$ Calendar/Ash Dissolve end-to-end. |

### 8.4 Required Kiro Toolkit Usage (Tracked in `/.kiro` & Final Write-Up)
To maximize the **Technological Implementation** score, Kiro shall establish and actively utilize:
1. **Spec-Driven Development (`/.kiro/specs/`):** Structured `requirements.md`, `design.md`, and `tasks.md` specs derived directly from this SRS before generating implementation code—clearly contrasted against ad-hoc vibe coding.
2. **Steering Docs (`/.kiro/steering/`):** Dedicated steering documents enforcing:
   * Product UX Guardrails (`GR-01` through `GR-06`),
   * Costume Contest Design System tokens & WCAG readability rules,
   * Code quality, TypeScript strictness, and zero-external-copyright-asset rules.
3. **Agent Hooks (`/.kiro/hooks/`):** Automated developer workflows (e.g., auto-running Property-Based Tests or type/lint verification on spec/core-logic edits, verifying `/.kiro` is not gitignored, syncing schema types).
4. **Kiro Crew / Custom Agents:** Specialized multi-agent crew orchestrating multi-modal ingestion, OCR/color extraction, contradiction detection, people dossiers, and micro-step task planning.
5. **MCP (Model Context Protocol):** Extending Kiro's capabilities meaningfully (e.g., connecting to weather/geocoding lookup, structured vault inspection, or design/documentation tooling).
6. **Property-Based Testing (PBT):** Mandatory PBT suites verifying mathematically critical invariants that standard unit tests miss:
   * **Decay Monotonicity & Pin Immunity:** Stale opacity/mist intensity increases monotonically with age, never drops below floor visibility, and pinned cards strictly remain at $0\%$ decay.
   * **Smart Expiry & Self-Destruct Safety:** Only cards with explicit `expiresAt <= now` dissolve; permanent cards (`expiresAt === null`) are **never** deleted under any clock/state transition.
   * **Brain Dump Timestamp Integrity:** Sliced cards from a continuous recording always maintain $0 \le \text{startSec} < \text{endSec} \le \text{totalDuration}$ with no negative or out-of-bounds jumps.
   * **Bi-Directional Task Sync Consistency:** Marking an `ActionItem` complete/dismissed from either the Index Card chip or the Temporal Grimoire screen always converges to the exact same state.
   * **Contradiction & Thread Symmetry:** Memory threads never self-link (`sourceCardId !== targetCardId`) and contain no duplicate edges.

---

## 9. Acceptance Criteria & Definition of Done

The product is considered **Submission-Ready** when all of the following are verified end-to-end:
- [ ] A user can drop text, a URL, a screenshot, a voice recording, and a multi-modal combo drop via the single capture bar in $< 3\text{ seconds}$ with $< 50\text{ ms}$ optimistic rendering.
- [ ] Silent AI digestion populates headlines, tags, OCR, visual color/layout metadata, transcripts, location/weather stamps, extracted tasks/dates, and Comparison Tables (for comparative voice drops).
- [ ] Brain Dump mode records a multi-topic rant and cleanly slices it into multiple cards with clickable EVP waveform fracture lines.
- [ ] Mist Decay fades older unpinned cards and clears smoothly under the cursor lantern; pinned cards remain crisp.
- [ ] Search accurately resolves fuzzy human-memory, Mood/Vibe, and Visual Color/Layout queries, animates the Séance Planchette + Astral Threads, highlights exact matches (jumping to audio timestamps), and renders a cited cross-capture synthesized answer.
- [ ] Contradiction Detector flags conflicting notes with Phantom Double-Exposure; People Dossiers auto-aggregate mentions; Serendipity Daily Shuffle pairs an old and recent memory; Compile turns multi-selected cards into a structured outline/checklist/summary.
- [ ] The Spatial Memory Map ("Astral Sea") renders interactive clusters, threads, and wax-sealed People Dossiers at smooth frame rates.
- [ ] The Temporal Grimoire (Calendar + Living To-Dos + Reminders) reflects extracted tasks/dates with one-tap overrides, Micro-Step splitting onto calendar slots, and context-attached notifications.
- [ ] Smart Expiry cards pulse with amber-to-crimson embers and visibly dissolve into rising ash particles upon expiration.
- [ ] All PBT suites pass, `/.kiro` is populated and tracked in Git (not gitignored), `LICENSE` (MIT) is at the repo root, live URL is deployed with pre-seeded demo data, and Kiro credits are requested by **Dec 1, 2026 (12:00 PM PT)**.