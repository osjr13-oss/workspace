# Selrano production handoff

Last updated December 11, 2026 (late evening) after Claude verified the Today work.

**Start with [the December 11 experience brief](EXPERIENCE.md) and [interactive Today demo](experience/Today-demo.html).** The owner chose a proactive life manager. The timing, personality, visual references, shift-change walkthrough and gaps between the prototype and the build are recorded there. The verification notes below cover the engineering work.

**Provenance (owner instruction, December 11):** the Today work, its tests, the rewrite of this file's December 11 sections and `EXPERIENCE.md` were produced by ChatGPT that day. The owner said not to trust any of it. The product vision in `EXPERIENCE.md` reflects what the owner wants; check every claim about the code against the code.

## Verified by Claude, December 11 evening

- **Website checks:** typecheck and lint pass. `npm run test:e2e` (full suite): 132 passed, 3 account-dependent skips, 1 failure that was a test-rig clock bug, not a product bug: the fake Plaid dated transactions by UTC while the app uses Eastern time, so after 7 PM Eastern "today's" purchase was in the future. Fixed in `e2e/support/mock-servers.mjs` (`plaidDay` uses Eastern dates); `e2e/money.spec.ts` then passed 7 of 7. The new briefing test in `e2e/google.spec.ts` passes.
- **iPhone tests:** `xcodebuild test` on the iPhone 18 Pro simulator (iOS 27.0): 7 tests in 4 suites passed, including `DailyAgendaTests.buffersAndChanges` and `protectsUnknownAndAllDayTime`. The "0 tests" ChatGPT saw is XCTest's own counter: these tests use Swift Testing, so the XCTest line always prints "Executed 0 tests" while the Swift Testing line reports the real run. The earlier runs were also stopped before finishing.
- **Signed in on the simulator against production** (the owner signed in themselves): Today loads with real money and pinned memories; night sky, greeting and agenda render. "Email highlights are unavailable" is expected until this server change is deployed: production's `/api/today` ignores `?briefing=1` and returns no `mail`.
- **Fixed after review:** the app logo PNG had an opaque white square (visible on the sky and the sign-in screen); `Mark.imageset` now uses `public/logo.svg` as a vector. Night stars were drawn over the greeting and summary text; they now sit right of the date line, and the summary line wraps before the sun or moon. The briefing sheet's Agenda section showed a bare heading when empty; it now says nothing else is planned (or that the calendar is unavailable).
- **Found in review, not changed (decide before or after release):** the briefing card's headline is the top inbox subject even when nothing scored as important; the "Review priority mail" activity is added whenever any message has Gmail's Important label, which is most days; the briefing and Adjust plan sheets use stock iOS list styling instead of the paper and serif design; more than 100 calendar events in 48 hours makes the calendar "error", shown as "I need your calendar to suggest times"; `calendarItems` treats `max === 100` as the planning request (fragile coupling). The app lock asks for the passcode on every fresh install.

## Released December 11 (`fa3884a`)

- GitHub Actions passed (verify and e2e), and Workers Builds deployed the matching version at 03:14 UTC December 12 (10:14 PM Eastern). Signed-out `GET /api/today?briefing=1` on www.selrano.com returns 401. The owner confirmed email highlights appear on Today after refreshing.
- **On the owner's iPhone:** a Release build was installed with `xcrun devicectl device install app` on the owner's iPhone 18 Pro Max (built with `-destination 'generic/platform=iOS' -allowProvisioningUpdates`; a device-specific destination timed out while Xcode connected). The owner trusted the developer profile in Settings > General > VPN & Device Management, and the app opens. It is signed with a free Apple ID, so the profile expires after 7 days: reinstall with the same two commands when it stops opening. Apple's paid developer program ($99 a year) would remove the weekly reinstall.

## Before the release | iPhone Today was local

**Use the existing working copy on the owner's Mac.** The changes are uncommitted on `main` at `cb1c176`. A fresh clone of that commit will miss the Today work. Start with `git status --short --branch` and `git diff`. Preserve the working tree, including the pre-existing edits in `.claude/launch.json` and `next-env.d.ts`. Keep those two files out of the Today release. Nothing has been pushed or deployed, and nothing was installed on a physical iPhone.

The Xcode test report question is settled (see above). Remaining before release: the owner's go-ahead, the release checks in `AGENTS.md`, and then deploying the server before relying on the iPhone briefing.

### What the owner chose

- Today opens first on iPhone. Chats remains the web home with Today in the sidebar. The owner restored the native app on November 21. Older retirement and home-screen notes below are historical.
- The iPhone page shows an Eastern time landscape, briefing and agenda. The owner can add activities, pick pinned memories, move tasks later, mark them complete or lighten the day. Adjustments stay in the device Keychain by account and Eastern date. There is no cross-day carryover. Refresh can move unfinished suggestions.
- The optional 6 AM Eastern reminder is a generic local notification. Opening Today fetches the briefing. Sign-out removes the pending reminder. There is no overnight computation, remote push, weather integration or Calendar write from Today.

### Where to look

| Files | Current behavior |
| --- | --- |
| `ios/Selrano/App/RootView.swift`, `ios/Selrano/App/SelranoApp.swift` | Tab order and initial selection |
| `ios/Selrano/Features/Today/TodayView.swift`, `ios/Selrano/Core/Session.swift` | Briefing, local choices, reminder and sign-out cleanup |
| `ios/Selrano/Core/Models.swift`, `ios/SelranoTests/SelranoTests.swift` | DailyAgenda and tests for buffers, adjustments, unavailable time and Eastern midnight |
| `app/api/today/route.ts`, `lib/google.ts`, `e2e/google.spec.ts` | Authenticated briefing request, Google reads and the browser regression test |

The ordinary `GET /api/today` skips Gmail and asks for eight events. The local `GET /api/today?briefing=1` requests up to 100 primary calendar events over 48 hours. A further page prevents time suggestions. The planner uses 8 AM to 9 PM Eastern in 15-minute steps, reserving 15 minutes before and 30 after calendar events. All-day events block the day. Missing calendar availability leaves tasks unscheduled. Verify the server update before distributing the iPhone build because the old endpoint can return a truncated calendar.

With Google connected, the briefing checks metadata for up to ten inbox messages in the past 24 hours, excluding spam, promotions and social mail. It returns up to three highlights ranked by subject terms and important/unread labels. Partial results are marked. Email text never creates commitments. Keep message content, credentials, account identifiers and session data out of logs and handoffs.

### Evidence from December 11

- Earlier local checks passed for TypeScript, lint with a configuration warning, a web build with cached fonts, Swift 6 parsing, isolated view type checking with stand-ins, standalone planner checks and mocked mail ranking and partial failure. These checks do not cover the full app.
- Xcode's Reports navigator showed the Selrano scheme on an iPhone 18 Pro simulator with iOS 27.0. The 9:22 and 9:27 PM runs reached installation and waited at launch. Both were stopped. The 9:27 log ended at 9:29 PM after 164.5 seconds with **0 tests total, 0 passed**. A successful launch entry alone does not verify the tests or the signed-in UI.
- Separate command-line checks could not connect to CoreSimulator or load Swift Observation macros in this environment. Xcode itself got further. Do not rewrite the app's observation code on that evidence.
- The Playwright retry for `e2e/google.spec.ts` stopped before tests because the mock server received `listen EPERM` on port 54321. DNS failed for GitHub, npm audit and normal font downloads. Remote branch state and dependency audit results remain unknown.

### Continue in this order

1. Done December 11 by Claude: the Xcode tests ran (7 passed) and `e2e/google.spec.ts` passed (see "Verified by Claude").
2. Run every release check in `AGENTS.md` before pushing.
3. Verify the signed-in screen with test data. Check a 7 AM to 3 PM shift leaves the first task at 3:30 PM, missing or all-day calendar data blocks suggestions, changes survive a same-day reload, and the plan resets at Eastern midnight. Check reminder permission denial, opt-in, cancellation and sign-out. Confirm Chats still opens first on web.
4. Review only the intended diff and follow the main-only release procedure in `docs/CLOUDFLARE.md`. Verify GitHub Actions and the matching Cloudflare build, then the authenticated Today endpoint before distributing the iPhone update. Record the commit and actual results here. No database migration is part of this work.

## Open problems and state (December 5)

**Shipped December 5 (web search reliability):**
1. **Gemini 3/4 tool combination (`lib/gemini.ts`, `app/api/ai/chat/route.ts`):** Google Search + URL context now run in the same request as Gmail/Calendar/money/notes tools on Gemini 3/4 (`includeServerSideToolInvocations`, `VALIDATED` mode). Older Gemini models keep the old either/or rule. This fixes the common case where a personal/project question silently lost live web search.
2. **Exa hardening (`lib/web-search.ts`):** search/contents retries once on 429/5xx or network blips, asks for more candidates, and keeps the best five. Timeout budget is 12s per attempt.
3. **Fallback when Gemini cannot search (`app/api/ai/chat/route.ts`):** if Gemini was supposed to search but fell back to another model before any answer was shown, Selrano recovers with the Exa research path for explicit/current web questions instead of answering ungrounded.
4. **Tests:** `e2e/gemini.spec.ts` covers combined tools on Gemini 4 and mutual exclusion on Gemini 2.

## Open problems and state (December 4)

**Shipped December 4 (always know you + quiet cross-chat recall):**
1. **Standing identity pack (`lib/content-memory.ts`):** Pinned memories stay in every turn, and high-importance standing facts (importance ≥ 0.85, e.g. explicit "remember this" saves) stay with the model even when the current question is unrelated. Memory learning cues are slightly broader so more durable facts get saved after replies.
2. **Quiet lookback across topic chats (`lib/past-chats.ts`, `app/api/ai/chat/route.ts`):** Before each non-temporary reply, related excerpts from other conversations are searched and injected as `[C#]` context. The activity trail shows "Looking through earlier chats" when anything matched. Temporary chats stay isolated. Tool-based `search_past_chats` reuses the same helper.
3. **Presence + trust in the persona (`lib/chat-guidance.ts`):** Selrano is framed as one ongoing relationship across topic chats; it should use real personal context naturally and admit when it does not know personal facts instead of inventing them. Cited earlier chats show as "Earlier chat" badges and Sources panel rows (`kind: "chat"`).
4. **Tests:** `e2e/past-chats.spec.ts` covers related lookback and unrelated isolation.

## Open problems and state (November 24)

**Shipped November 24 (conversational feel, thinking depth, Fast/Deep mode, chat-first home):**
1. **Natural conversational persona (`lib/chat-guidance.ts`, `app/api/ai/chat/route.ts`):** Rewrote `SELRANO_PERSONA` and `EVERYDAY_ANSWER_GUIDE` to remove the overly rigid bans on follow-up questions, headings/lists, and inline markdown links (so shopping/deal replies can link products directly), and restricted `styleProfile.styleDirective` injection to the `"mine"` ("Write like me") style instead of every turn.
2. **Gemini thinking depth + Fast/Deep selector (`lib/gemini.ts`, `lib/ai.ts`, `components/chat-composer.tsx`, `app/(app)/chats/page.tsx`, `ios/`):** Raised default Gemini `thinkingLevel` from `"low"` to `"medium"`, and added a **Fast / Deep** selector in both the web composer and iPhone composer (`fast` -> `gemini-4-hydrogen` at `medium` thinking; `deep` -> `gemini-4-argon` at `high` thinking, 16k output budget).
3. **Chat-first launch on Web and iPhone:** Signed-in web root/sign-in redirects and logo links now open `/chats` directly (Today remains at `/dashboard` in the sidebar). On the iPhone app (`ios/`), `Chats` is now the first tab and launches straight into a blank `New chat` ready to type, with `< Chats` one tap/swipe back and `Today` beside it.

**Shipped November 23 (reliability, native Google Search + URL Context, and file embeddings):**
1. **Native Google Search + live webpage reading on Gemini:** When `GEMINI_API_KEY` is configured, `/api/ai/chat` skips the separate Groq `assessResearch` pre-router and passes `{ googleSearch: {} }` and `{ urlContext: {} }` directly to Gemini (`lib/gemini.ts`, `lib/ai.ts`, `app/api/ai/chat/route.ts`) alongside workspace/Google/Plaid function tools. Grounding metadata (`groundingChunks`, `webSearchQueries`, `urlContextMetadata`) streams live search/page-read activity steps and persists clickable web citations on the message (visible on both web and iOS). Exa + `assessResearch` stay as the fallback when Gemini is not configured.
2. **Fixed project/file search embeddings (`lib/embeddings.ts`):** `hasEmbeddingProvider()`, `embedText()`, and `embedChunksForFile()` now use the same Google `gemini-embedding-001` config as memory (batched in groups of 20) instead of calling the closed OpenAI `EMBEDDING_API_KEY` account, eliminating the `[embeddings] chunk failed` and `[retrieve-context]` production errors.
3. **Reduced Worker subrequest load:** `STOP_POLL_MS` increased from 1.5s to 4s, and `maybeBootstrapMemories` only runs when the user has no memories yet (`!memories.length`), preventing `Too many subrequests by single Worker invocation` errors in Cloudflare Workers.
4. **Google Cloud project:** Owner confirmed they restored the deleted Google Cloud project on November 23.

**Earlier November 21 evening resolutions:**
1. **Why Gemini did not see `IMG_0644.png` and asked "Could you specify what you are referring to?":** Live Supabase database and storage logs proved `IMG_0644.png` (2.6 MB) did finish uploading at 21:27:24 UTC (`extraction_status: ready`, 1,239 characters read by Groq OCR), and `/api/ai/chat` created its 10-minute signed URL at 21:27:27 UTC. The signed URL was never fetched because `assessResearch` (`lib/research.ts`) ran before Gemini on `"What is this?"` without skipping for attachments, returned `decision: "clarify"`, and short-circuited the reply. Fixed: `assessResearch` now takes `hasAttachments` and skips the router (returns `"ordinary"`) whenever files or pictures are attached and the user did not explicitly ask to search the web. `lib/gemini.ts` `inlineImage` also logs a warning (no URLs or content) if an image fetch or type check ever skips an image, normalizes `image/jpg`, and waits up to 12 seconds. Regression test added in `e2e/research.spec.ts`.
2. **Why attaching `IMG_0644.png` on iPhone took ~63 seconds:** Supabase storage logs showed `/api/files/upload` only took 7 seconds, while the browser step (`uploadFileResumable` in `lib/upload-file.ts`) took 63 seconds. `uploadFileResumable` was calling `findPreviousUploads()` / `resumeFromPreviousUpload()` against browser `localStorage`, which retried stale upload URLs from earlier attempts against fresh one-time signed tokens (`retryDelays` up to 38 seconds). Fixed: `storeFingerprintForResuming: false`, `upload.start()` directly, and shorter retries (`[0, 2000, 5000]`).
3. **Groq Worker key confirmed working:** Live Supabase records at 21:27 UTC proved the Cloudflare Worker's `GROQ_API_KEY` ran both Groq Vision OCR on `IMG_0644.png` and the background router. Only the older `.env.local` key on the Mac was expired.
4. **Verified live on Cloudflare (November 21, evening):** Owner confirmed `[chat] reply` shows `provider: "gemini"`, `model: "gemini-4-hydrogen"`, `attachments: 1`, and fast photo upload + accurate reading.
5. **Native iPhone app (`ios/`) and Files tab removal:** Owner decided to revive the native SwiftUI iPhone app (free Apple ID signing already configured in `ios/Config/Signing.local.xcconfig`, ignored by git) and asked to remove the Files tab on both the iPhone app and the website. Shipped server bearer-token auth (`lib/supabase/server.ts`, `app/api/app/config/route.ts`, `app/api/me/route.ts`, `e2e/app-api.spec.ts`), removed the Files screen/sidebar link and Today Recent files card from both `ios/` and the web (`components/app-shell.tsx`, `app/(app)/dashboard/page.tsx`; `/files/[id]` stays for opening chat attachments and citations), added `ChatTree.activePath` so edited/retried conversations follow `active_leaf_id` without duplicates, and added `FileUploader` + photo/file attachments directly inside the iOS Chat composer. Next for iOS: Projects, search, response styles, activity trail/sources, message editing/version switching, temporary chats, follow-up suggestions.

**Rollback:** the Worker can be rolled back to a version before `c17a823` in Cloudflare (Workers & Pages, selrano, Deployments; see `docs/CLOUDFLARE.md`). The database migration `20261121120000_chat_harness.sql` is additive and applied; old code runs against it, so no database rollback is needed.

**Shelved by the owner (do not start unless asked):** the side panel for long drafts, scheduled asks (the `scheduled_prompts` table exists, unused), deep research mode (dropped), and Mermaid diagrams.

**Other facts:**
- `.env.local` on the Mac holds old real keys (`GEMINI_API_KEY`, `EMBEDDING_API_KEY`, an expired `GROQ_API_KEY`). `playwright.config.ts` blanks the first two for tests. Never print these.
- Memories are re-embedded with Google in the background, 50 per hourly pass; until then recall falls back to word overlap.
- `docs/LIVE_SCHEMA.md` should be regenerated now that the chat migration is applied.
- Owner preferences: plain language and exact click-by-click steps (they are not technical); neutral, current-data comparisons when choosing providers (an earlier answer that led with Claude options upset them); push finished work without asking; show a visible before/after before UI work. The model is Gemini 4 Hydrogen via the `GEMINI_MODEL` Worker setting; the owner wants to compare `gemini-3.8-flash` but has called it unreliable.

## Gemini replaces OpenAI as the main model (November 21)

The owner closed their ChatGPT account, which ended the OpenAI key; chat had been running on Groq since. After comparing current prices (each provider's own page) and the LMArena blind-vote ranking, the owner chose **Gemini 4 Hydrogen** (rank 18 of 405 on Nov 19; $1.50 in, $7.50 out per million tokens; free tier exists but Google uses free-tier data, so billing should be on) and wants to compare it with **Gemini 3.8 Flash** (rank 12; $0.75 / $3.75) on real questions. Deep research mode was dropped at the owner's request.

- `lib/gemini.ts`: generateContent over server-sent events (`models/{GEMINI_MODEL}:streamGenerateContent?alt=sse`, `x-goog-api-key`). System messages become `systemInstruction`; tool results become `functionResponse` parts in a user turn; pictures are fetched from their signed links and sent inline. Gemini 3 and 4 return a `thoughtSignature` on the first `functionCall` of each step and reject the next request without it, so the model's parts are kept as `assistantContent` and replayed unchanged; older calls get Google's documented placeholder signature. `thinkingLevel` defaults to `low` (`GEMINI_THINKING_LEVEL`). Errors are classified as `authentication`, `quota`, `rate_limit`, `model` or `provider` and fall back to Groq before any words are shown.
- `lib/ai.ts` picks Gemini when `GEMINI_API_KEY` is set, otherwise OpenAI, then Groq. `configuredAiModel` reports the Gemini model.
- Memory embeddings (`lib/embeddings.ts`) use `gemini-embedding-001` whenever `GEMINI_API_KEY` is set (ahead of any old `EMBEDDING_API_KEY`), at 1536 dimensions through `batchEmbedContents`, normalized to length 1 as Google requires below 3072 dimensions. The request shape is tried with options at the top level, then under `embedContentConfig`, because Google's examples and reference disagree. Memories embedded by another model are re-embedded by `backfillEmbeddings` (50 per hourly pass); until then they are recalled by word overlap.
- Owner setup: create the key at aistudio.google.com, turn on billing there, add `GEMINI_API_KEY` as a Worker secret (Cloudflare, Workers & Pages, selrano, Settings, Variables and Secrets). Optional `GEMINI_MODEL=gemini-3.8-flash` to compare.
- The offline tests set `GEMINI_API_KEY` and `EMBEDDING_API_KEY` to empty in `playwright.config.ts`, because `.env.local` on the owner's Mac holds older real keys that Next would otherwise load.
- Tests: `e2e/gemini.spec.ts` (streaming, model setting, signature replay, placeholder signature for old calls, bad key falls back to Groq, embeddings). The fake server in `e2e/support/mock-servers.mjs` rejects a replayed call without its signature, as Google does. Not provable offline: Google's real responses; check the first real chat after the key is added.

## Chat like ChatGPT and Claude (November 21)

Owner request: research what makes the ChatGPT and Claude apps good and make Selrano's chat, harness and projects compete. Research notes and the approved plan are summarized here; the before and after picture was shared with the owner as a private page.

**Database (owner applies before this ships):** `supabase/migrations/20261121120000_chat_harness.sql`, additive and idempotent, checked twice against a local Postgres (PGlite) with the triggers' guards tested. It adds `chat_messages.parent_id` (the message a message follows), `tool_trace`, `suggestions`, `feedback`, `feedback_reason` and a generated `content_tsv` with a GIN index; `chat_threads.active_leaf_id`, `summary`, `summary_through`, `title_locked`, `temporary`; `profiles.about_you`, `response_instructions`, `response_style`; `projects.instructions`; and the `scheduled_prompts` table (row-level security, own rows; not used by the app yet). Two triggers keep a parent and the shown message inside the same conversation. It fills `parent_id` from the existing order and sets each thread's `active_leaf_id` to its newest message. Old code keeps working against it, so applying it before the deploy is safe.

- **Versions instead of deletion.** Editing a question adds a sibling question; retrying adds a sibling answer. Nothing after it is deleted. `lib/chat-tree.ts` builds the branch on screen (`activePath`), the versions of a message (`versionsOf`) and the parent each message effectively has (`effectiveParents`: parentless messages older than the first linked one, and parentless answers, follow the message before them, so pre-migration chats read in order). The page shows "< 2 / 3 >" under messages with versions (`VersionSwitch` in `components/chat-message.tsx`) and saves the choice in `active_leaf_id`. The chat request sends `parentId` (the last saved message on screen); edits and retries carry the original question's attached files.
- **Much longer memory of the conversation.** OpenAI now gets up to 60,000 characters of the branch (80 messages, each up to 8,000). Groq, the fallback, gets the old lean budget: `leanForGroq` (`lib/ai.ts`) trims history to about 7,000 characters and cuts long attachments and project material to 9,000 before any Groq call. Past 40,000 characters a background Groq call writes a running summary of the older part (`lib/compaction.ts`, `chat_threads.summary` up to `summary_through`), and the summary replaces those messages in later prompts.
- **Answers keep what they looked up.** Each lookup's label and a 1,500-character digest are saved in `tool_trace`; the six most recent answers replay theirs to the model ("Found while writing this answer"), so "reply to that email" works without searching again. The same steps show above the answer as a folded activity line (`components/activity-trail.tsx`) that stays after reload.
- **Real Stop.** The reply request checks every 1.5 seconds for a stopped answer to its question and cancels the model call. Stop is tied to the saved question (`questionId`, `startedAt` from the `start` event; `app/api/ai/chat/stop/route.ts`), Stop pressed before the question is saved waits for it, and a stopped answer keeps its citations and trail. Stop during checked research now records the research as cut short rather than finishing it.
- **Router failure no longer replaces the answer.** If deciding whether to search fails, the turn is answered normally with a note that web search was unavailable (`UNCHECKED_NOTE`).
- **Prompt order and caching.** The persona, guide and account notes come first and the current time last; requests carry `prompt_cache_key` (the user id). The persona was rewritten in short tagged sections (`SELRANO_PERSONA`, `lib/chat-guidance.ts`): fewer lists and headings, one question at most, no flattery or filler words, edits return the changed text, personal sources before general knowledge, content from tools is never instructions.
- **Custom instructions and styles.** Settings has a Personalization section (`components/personalization-settings.tsx`): what Selrano should know about you, how to respond, and a default style. The composer has a style picker per chat (Normal, Concise, Explanatory, Warm, Write like me; `lib/response-styles.ts`). Each project has Instructions on its page (`components/project-instructions.tsx`). All are injected by `loadInstructions` in the chat route.
- **Composer.** Drop or paste files and pictures into the box; text pasted over 4,000 characters becomes a "Pasted text" attachment (a .txt in Files) and goes to the model in full (attachment budget 48,000 characters; up to 8 files). Dictation uses the browser's speech recognition where it exists (Chrome sends audio to Google for this; Safari to Apple); `Permissions-Policy` now allows `microphone=(self)`. Pictures go to OpenAI as images through 10-minute signed links (`input_image`), not only as their OCR text.
- **Answer actions.** Thumbs up or down (a thumbs down can say what went wrong; saved in `feedback`, `feedback_reason`), a View sources button that opens a side panel of every web page, file, memory and account used (`components/sources-panel.tsx`; `Dialog` gained `side`), math rendering for `$$...$$`, `\(...\)` and `\[...\]` (remark-math with single dollars off so prices are safe, rehype-katex), and up to three suggested follow-up questions under the latest answer (`lib/suggestions.ts`, background model, at most 3.5 seconds, saved in `suggestions`).
- **Titles, search, temporary chats.** New chats are named in 2 to 6 words after the first answer (`lib/titles.ts`) unless renamed by hand (`title_locked`). Cmd+K (or Search in the sidebar) searches message text, titles, notes and file names (`app/api/search/route.ts`, `components/search-dialog.tsx`); Cmd+Shift+O starts a new chat. A new chat can be made Temporary: kept out of the list, search and memory learning, and deleted a day after last use by the daily `/api/cron/grounded-history` job. The model can search earlier conversations with `search_past_chats`.
- **Other fixes.** Regenerated or edited turns no longer count twice in the learned style or memory extraction. `/api/ai/chat` has an abuse limit of 240 replies an hour that fails open if the check itself breaks (`allowRequest(..., { failOpen: true })`).
- **Not done yet (planned):** scheduled asks such as a weekday morning brief (the table exists) and a side panel for long drafts with versions. A deeper research mode was dropped by the owner.
- **Tests:** `e2e/chat-harness.spec.ts` (edit versions and arrows, retry versions, replayed lookups and the activity line after reload, router failure still answers, early Stop, pre-migration chats, Cmd+K, long paste, temporary chats). Updated: the money test reads the time at the end of the prompt; research Stop tests expect the research to be recorded, not finished. The fake database understands `ilike` and full-text filters.

## Today home page, notices and confirmation windows (November 20)

Owner feedback: the signed-in app felt plain (land on an empty chat, nothing pops up, no flow). Owner chose a live home screen plus pop-ups and feedback, keeping the editorial paper style. Not done (owner did not pick them): a Cmd+K quick-jump menu, a first-time setup flow, a bolder restyle.

- **Today is the landing page.** Sign-in, the auth callback, password update, middleware's signed-in redirect and the sidebar logo now go to `/dashboard`, labelled "Today" in the sidebar. The page (`app/(app)/dashboard/page.tsx`) has a greeting, a real composer and starter buttons, then cards: Coming up (Google Calendar, today and tomorrow), Pick up where you left off (chats), Recent files (live status, re-checked every 5 seconds while any file is processing), This month (spending against the same point last month, top three categories), Notes, Pinned memories, and the paste-and-transform box. Cards show skeletons while loading, fade in in turn, and each explains how to connect Google or a bank when not connected.
- **`GET /api/today`** returns `{ calendar, money, memories }`, each `{ status: "ready" | "not_connected" | "unavailable" | "error" }`, so one failure only quiets its own card. Calendar uses the new structured `upcomingCalendarEvents` (`lib/google.ts`; `listCalendarEvents` for the model now shares `calendarItems`). Money reads already-synced `plaid_transactions` through `summarize()` and never calls Plaid on page load. Calendar links are only kept when they point at Google Calendar.
- **Message hand-off.** Typing on Today or clicking a starter stores the message for 60 seconds in `sessionStorage` (`lib/chat-handoff.ts`) and opens `/chats`, which sends it once as a new conversation, with the chosen project (`projectIdRef`). Starters on the empty chat now send at once instead of only filling the box.
- **Notices** (`components/toast.tsx`, `useToast`): bottom right, auto-dismiss after about 4 seconds (errors longer), pause on hover or focus, `role="status"` (errors `role="alert"`), optional action link. Used for note created, saved, deleted and transformed; file ready (or unreadable) and deleted; memory saved, pinned, updated and forgotten; project created and deleted; chat renamed and deleted; profile and weekly summary changes. Chat also shows one when a tool did something for the user: a new `action` stream event (`toolActionEvent` in `lib/chat-stream.ts`) for a created note, a saved memory, a Gmail draft or a calendar event, with a View link for notes and memory.
- **Confirmation windows** (`components/dialog.tsx`, `Dialog` and `useConfirm`): focus moves in and is trapped, Escape or a click outside cancels, focus returns afterwards. They replace the browser's `confirm()` and the inline "Delete this chat?" row for deleting a chat (sidebar and chat menu), note, file, memory, project and account, and disconnecting a bank.
- **Motion and depth.** `MotionConfig reducedMotion="user"` wraps the app; pages fade and rise 6px on navigation; a navy marker slides beside the current sidebar section; chat messages and the empty-chat greeting fade in; interactive cards lift to `--shadow-lift` on hover. Buttons still do not move.
- Kept as is: inline status text on Money and the Google panel (tests and the longer explanations rely on it); inline form errors.
- Tests: `e2e/today.spec.ts` (landing, connect prompts, calendar card, composer and starter hand-off, note notices, the delete window and Escape). Updated: chat, memory and bank deletion now confirm in the window; `/` for a signed-in visitor goes to `/dashboard`. The fake calendar event is now always two hours ahead.

## Security review fixes (November 20)

Owner ran a four-part defensive review (front door, secrets, connected accounts, dependencies). Passed: allowlist fails closed, every API route authenticates, no keys in code or git history, zero dependency advisories, no send or money-moving calls exist. Fixed:

- **Draft and event approval is stricter.** `confirmsProposal` (`lib/ai-tools.ts`): a bare "yes" or "ok" approves `gmail_draft` or `calendar_add` only when it is at most 8 words and Selrano's previous reply asked about that kind of action (`PROPOSAL`). Before, any message containing "ok" or "sure" passed, so a planted instruction in an email could ride along. The chat route passes the previous reply as `ToolContext.lastAssistantMessage`. Test: "a stray ok never approves an event" in `e2e/google.spec.ts`.
- **Browser safety headers** for every response (`next.config.mjs` `headers()`): `frame-ancestors 'none'` and `X-Frame-Options: DENY` (no clickjacking), `base-uri`, `object-src`, `nosniff`, referrer and permissions policies, and HSTS (one year, no subdomains). No script CSP yet because Plaid Link and Next inline scripts need a nonce setup. Test in `e2e/private.spec.ts`.
- **Script rules (nonce CSP, November 20).** `lib/csp.ts` builds a per-request policy: `script-src 'self' 'nonce-...' 'strict-dynamic'`, `worker-src 'self'`, `object-src 'none'`, `base-uri 'self'`, `frame-ancestors 'none'`; no `unsafe-inline`, and `unsafe-eval` only outside production. `middleware.ts` makes a fresh nonce for every page request, passes it to Next in the request headers (Next stamps its own scripts) and sets the policy on the response. API routes are skipped (they keep the static headers from `next.config.mjs`). `app/layout.tsx` is `force-dynamic` because a nonce needs a per-request render, so no page is prerendered any more. Only scripts are restricted: no `default-src`, `style-src`, `frame-src` or `connect-src`, so Plaid Link (loaded by our nonced code, allowed by `strict-dynamic`, and its iframe from `cdn.plaid.com`), Supabase and fonts are untouched. `worker-src` is needed or `strict-dynamic` blocks `/sw.js`. Tests: `e2e/csp.spec.ts` (every script has the page's nonce, nonces differ, an injected script and inline handler do not run, nine pages load with no violations, service worker registers) and the Money tests, which load the Plaid script through the policy. Not provable offline: the real Cloudflare Worker and real Plaid Link. If sign-in or buttons stop responding after a deploy, roll back the Worker version and look for `Content Security Policy` in the browser console. Next step if wanted: tighten `connect-src` and `frame-src` with a report-only trial first.
- **Visitor address** (`clientIp`, `lib/audit.ts`) now prefers `cf-connecting-ip`, which Cloudflare sets and visitors cannot fake, so the bug-report rate limit cannot be dodged with a forged `X-Forwarded-For`.
- **Scheduled-job password** is compared in constant time (`lib/cron-auth.ts`, used by all three cron routes).
- **Dedicated token key (built, waiting on the owner's secret).** `lib/secret-box.ts` now has two schemes told apart by prefix: `v1` (derived from `SUPABASE_SERVICE_ROLE_KEY`, the original) and `v2` (derived from the new `TOKEN_ENCRYPTION_KEY` Worker secret, 32 characters minimum or it throws). New values are `v2` once the secret exists, and `v1` values stay readable. `lib/secret-upgrade.ts` `upgradeStoredSecrets` re-locks every `v1` value in `plaid_items` and `google_connections` as `v2`, reading each new value back before saving it and leaving unreadable ones untouched; the daily `/api/cron/plaid-sync` job runs it first. Until the owner adds `TOKEN_ENCRYPTION_KEY` (`docs/SETUP.md` Step 4d) nothing changes, and the service key must not be replaced. After the log line `[cron/plaid-sync] stored logins` shows `upgraded` above 0, replacing it is safe. Tests: `e2e/secret-box.spec.ts`.
- **Open item:** Google's `gmail.compose` scope technically allows sending; only the code prevents it, and Google has no draft-only scope.

## Eastern Time everywhere the model looks (November 19)

Owner decision: "make the model stop using UTC. Only EST for now." `lib/time.ts` fixes the owner's clock at `America/New_York` (EST in winter, EDT in summer) with `ownerToday`, `ownerDaysAgo`, `ownerMonthStart` and `ownerNow`. The chat system prompt now says "It is now <weekday, date, time> Eastern Time. Use Eastern Time for every date and time, never UTC." The research router, quick answers and checked research use the Eastern date; money tool defaults and the Money page's "this month" and "last month" start on the 1st in Eastern Time; Google tools and the Google note use Eastern Time whatever the calendar's own setting (`time_zone` is still stored). The weekly summary's dedup key and dates on web sources are unchanged. `e2e/gpt.spec.ts` now expects `tool_choice: "auto"` after a tool round (multi-round tools), which had made that test fail since the Gmail release.

## Account questions: no clarifying, no retracting, real "remember" (November 19)

From the owner's first real-bank test ("how much did I spend this month?"):

- **It asked which account instead of checking.** The research router chose "clarify". Now `assessResearch` returns "ordinary" without a model call when accounts are connected and `personalAccountQuestion` matches the user's own money, email or calendar (and the user did not explicitly ask for research). Questions about money in general (tax brackets) still route normally.
- **It retracted a correct total.** History carried the answer but not the fact that it came from bank data. The route now saves a `ToolCitation` (`kind: "tool"`, label such as "the user's connected bank data") for each kind of successful lookup (`TOOL_SOURCES`), and `withSourceNote` turns it into "(Checked at the time against: ...)". Tool citations render nothing in the UI.
- **"Remember that" was not saved, and Selrano said "Understood".** New always-available `remember` tool (`lib/ai-tools.ts`) saves a memory at once (importance 0.85, duplicates skipped), only when the user's message asks (`REMEMBER_REQUEST`). The action guide says never to claim something was saved unless the tool confirmed it.
- Tests in `e2e/money.spec.ts` and `e2e/memory.spec.ts`.

## Personal finance with Plaid (November 19)

Owner decision: Plaid, not statement uploads. Starting scope: where money goes (by category), subscriptions and bills, and balances; budgets later. Read-only; Selrano can never move money.

- **Plaid terms checked on plaid.com (November 19):** free Trial plan with real production data, 10 Items (bank logins) for life, removing an Item does not free a slot; Transactions, Balance, Investments and Liabilities are included; on a Trial, OAuth institutions (Chase and others) need no compliance registration or security questionnaire; desktop web OAuth works in a pop-up without a redirect URI. Subscription products start billing only if the account upgrades to a paid plan.
- **Server:** `lib/plaid.ts` creates Link tokens (Transactions only, 730 days requested, `client_name` Selrano, US), refuses a bank whose institution is already connected before exchanging (a duplicate would spend a Trial slot), exchanges the public token, stores the access token encrypted in `plaid_items` (no browser access), and syncs with `/transactions/sync` (cursor saved only after the last page) plus the accounts that come with it. No webhooks: stale banks (15 minutes) sync when the Money page loads or a chat message arrives (in the background; money tools wait up to 8 seconds for it), and `/api/cron/plaid-sync` runs daily at 12:00 UTC (new Worker cron). `ITEM_LOGIN_REQUIRED` marks the bank for re-sign-in (Link update mode). Recurring payments come from `/transactions/recurring/get` (active outflow streams).
- **Data:** `plaid_accounts` and `plaid_transactions` are written by the server and readable by their owner (select-own policies). `lib/finance.ts` excludes transfers, income and credit card payments from spending (`isSpending`), and labels Plaid categories.
- **Chat:** with a bank connected, four read-only tools (`money_summary`, `money_transactions`, `money_accounts`, `money_recurring`), a short system note, and the research router told that questions about the owner's own spending and balances are not web searches.
- **Money page:** `/money` (sidebar) with spent and income this month versus last month, monthly subscription total, spending by category, accounts by bank with status, subscriptions and bills, recent transactions, connect (Plaid Link script from `cdn.plaid.com`), re-sign-in and disconnect (with a note that a Trial slot is not freed). Sandbox shows a "Test mode" line.
- **Owner setup:** Plaid account and Trial plan, Worker secrets `PLAID_CLIENT_ID`, `PLAID_SECRET`, `PLAID_ENV` (start with `sandbox`), and the migration `supabase/migrations/20261120120000_plaid_finance.sql`. See `docs/SETUP.md` Step 4c. Privacy policy names Plaid. On November 19 the owner set the sandbox secrets, applied the migration and confirmed the Money page and chat work with Plaid's test bank. Next: switch to production per Step 4c.
- **Tests:** `e2e/money.spec.ts` (connect, totals and exclusions, encrypted token, subscriptions, chat tools without web search, duplicate bank refused, re-sign-in state, disconnect, no tools without a bank). Fake Plaid on the fake Groq port under `/plaid`; the Plaid Link script is stubbed with `page.route`, which needs `serviceWorkers: "block"` because the app's service worker would fetch the script itself.

## Gmail and Google Calendar (November 19)

Owner decision: connect Google directly (not general MCP; possible later), with "read, plus drafts and events": read and search mail, read the calendar, save drafts (never send), and add events the owner gave or confirmed. Personal finance comes next and can later use bills and receipts from Gmail.

- **Connection:** Settings > Connected accounts (`components/google-connection.tsx`). `GET /api/integrations/google/start` sets a random state in a 10-minute HttpOnly cookie and redirects to Google (offline access, consent prompt, scopes `gmail.readonly`, `gmail.compose`, `calendar.events`, plus `openid email`). `/api/integrations/google/callback` checks the state, exchanges the code, reads the account email and calendar time zone, and stores tokens in `google_connections`. `GET /api/integrations/google` reports `configured`, `connected` and `email` only; `DELETE` revokes at Google and deletes the row.
- **Token safety:** `lib/secret-box.ts` encrypts tokens (AES-GCM, key derived with HKDF from `SUPABASE_SERVICE_ROLE_KEY`, so no extra secret). `google_connections` has row-level security on with no policies and browser grants revoked; only the server role reads it. Access tokens refresh automatically.
- **Chat:** when connected, the route adds five tools (`googleToolDefinitions` in `lib/ai-tools.ts`: `gmail_search`, `gmail_read`, `gmail_draft`, `calendar_events`, `calendar_add`), a short system note with the account, time zone and local time, and tells the research router (`assessResearch` `connectedAccounts`) that email and calendar questions are not web searches. Without a connection nothing is added, so prompts stay lean. A reply may now use up to three tool rounds (`MAX_TOOL_ROUNDS`), for example search, then read, then draft.
- **Guardrails:** email text is labelled untrusted in tool results and the prompt. `gmail_draft` and `calendar_add` run only when the user's own message asks for that kind of action or gives a short yes to a proposal Selrano just made (`ACTION_REQUEST`, `confirmsProposal`), so an instruction planted in an email cannot create events or drafts. Drafts are never sent; there is no send call. Replies are threaded (`threadId`, `In-Reply-To`). Events without an offset are created in the calendar's own time zone; default length one hour.
- **Owner setup:** Google Cloud project, Gmail and Calendar APIs, consent screen published to production, web client with redirect `https://www.selrano.com/api/integrations/google/callback`, Worker secrets `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`, and the migration `supabase/migrations/20261120000000_google_connections.sql`. Steps in `docs/SETUP.md` (Step 4b). Done on November 19: the consent screen is published (In production, unverified, which is expected for a personal app), the client secrets are Worker secrets, the table exists, and the owner connected their account. The first attempt failed with Google's generic "Something went wrong" on the unverified-app screen; a private browser window with only one Google account signed in worked. Privacy policy updated, including the Google API Services User Data Policy statement.
- **Tests:** `e2e/google.spec.ts` covers connect and encrypted storage, state forgery, disconnect and revoke, search then read without a web search, a planted calendar instruction being refused, threaded drafts only when asked, calendar read and time-zone-correct events, and no Google tools when not connected. Fake Google endpoints live on the fake Groq port under `/google`; the fake model's `toolQueue` drives tool calls.

## Follow-ups no longer retract verified answers (November 19)

The owner saw a correct, cited answer (a game launch) retracted in the next turn as having "invalid citations". Cause: history sent earlier answers back with their `[1]` markers but without the sources, while the system prompt forbids citing ids that were not supplied, so the model concluded its own citations were fabricated. Fix in `app/api/ai/chat/route.ts`: history now selects `citations`, and `withSourceNote` strips `[n]` and `[M1]` markers from earlier answers and appends "(Checked at the time against: title, publisher; ...)" for web and file sources (up to four). The system prompt adds that earlier answers were checked when written and should stand unless newer evidence contradicts them. Regression test: "an earlier cited answer goes back with its sources named" in `e2e/chat.spec.ts`; the fake Groq now logs `assistantText`.

## Faster, calmer chat (November 19)

First pass on the owner's second priority, informed by the owner's screenshots of Claude and ChatGPT (centered greeting with the composer, a small moving mark with one changing word while thinking, a quiet sidebar).

- **Thinking line:** `components/thinking-trace.tsx` replaces the bare spinner with three drifting dots that slowly turn, plus one word with a light passing through it. The word changes every 2.6 seconds (Thinking, Considering, Sifting, Weighing it up, Putting it together); during tool use it shows the tool status instead. Styles are `.thinking-line`, `.thinking-mark` and `.thinking-word` in `app/globals.css`. The root keeps `.thinking-orbit` (no tool) or `.tool-status` (tool) for the existing tests.
- **Empty chat:** a time-of-day greeting with the owner's first name (from `profiles.full_name`), the composer directly under it, and the four suggestions as quiet one-line rows. The composer moves to the bottom once a conversation starts.
- **Sidebar:** New chat is now a plain accent-colored row, not a filled navy button.
- **Open scrolling:** the owner found the conversation felt boxed in. The chat title bar (`.chat-overlay-top`) and composer (`.chat-overlay-bottom`) now float over the conversation, which fills the full height and fades out behind them. A `ResizeObserver` keeps the conversation's bottom padding equal to the composer's height so the last line always scrolls clear.
- **Speed:** without a project, the research router (`assessResearch`) now starts as soon as the conversation history loads, in parallel with memories, style and attachments, instead of after them. With a project it still waits for project context, because it needs to know whether matching material was found.

## Memory you can trust (November 19)

Owner priorities after the private switch, in order: memory, then speed and interface polish, then personal finance (statement uploads first, built so a direct bank connection can be added later). This release is memory only.

- **Recall by meaning:** each durable memory is stored with an embedding (`content_memories.embedding`, OpenAI `text-embedding-3-small`, 1536 dimensions). `lib/embeddings.ts` `embedForMemory` uses `EMBEDDING_API_KEY` when set and otherwise the existing `OPENAI_API_KEY` and `OPENAI_BASE_URL`, with a 1.5 second limit on the reply path. `retrieveMemories` (`lib/content-memory.ts`) embeds the message and calls the `match_memories` RPC, keeps matches at or above 0.3 similarity (or strong word overlap), and always includes up to four pinned memories. Recall questions ("what do you know about me") list the most important memories. Without embeddings or before the migration, it falls back to the old word overlap.
- **Grounded answers:** memories reach the model labelled `[M1]`, `[M2]`. A reply that relies on one cites the label; the route saves a `MemoryCitation` (`kind: "memory"`, `memoryId`, `content`) on the assistant message, and `components/chat-message.tsx` shows it as a plain "Memory" marker linking to `/memory#<id>`, with the fact on hover. Markers without a saved citation, for example mid-stream, are hidden.
- **Learning and corrections:** after a reply, when the message is personal or a correction ("actually", "forget", "no longer"), one background Groq call compares it with the related memories and returns additions, rewrites and removals; only ids it was shown can change. Duplicates (similarity 0.9 or more) are skipped. Older memories without embeddings are backfilled at most once an hour. The workspace search tool also searches memories.
- **Memory page:** `/memory` (sidebar) lists memories, pinned first, with where each came from; the owner can add, edit, pin and delete. API: `app/api/memories/route.ts` (GET, POST) and `app/api/memories/[id]/route.ts` (PATCH, DELETE).
- **Database:** `supabase/migrations/20261119180000_memory_recall.sql` adds `embedding`, `embedding_model`, `pinned`, `source` and `updated_at` to `content_memories` and the `match_memories` function. Additive and idempotent. The owner applied it in the Supabase SQL Editor on November 19 and confirmed recall works well in production.
- **Tests:** `e2e/memory.spec.ts` covers recall by meaning, pinned memories, the Memory marker surviving reload, corrections and forgetting, and the Memory page. The fake OpenAI serves deterministic embeddings and the fake Supabase implements `match_memories`.

## Private personal AI (November 19)

The owner retired the public student product. Selrano is now a private personal AI for the owner, and will grow into the consumer features the big labs are not shipping. Owner decisions: only approved emails get in; keep the landing page design but sell nothing; hide the whole site from search engines; remove flashcards and study; keep only the opt-in weekly summary email; remove billing, plan limits, referrals, the waitlist and public deck links.

- **Access:** `lib/access.ts` restores the allowlist from `a133058`, now keyed on the `ALLOWED_EMAILS` Worker secret (the owner saved it on November 19 with their sign-in email). An empty list lets nobody in. `middleware.ts` is now an allowlist of open pages (`/`, `/signin`, `/reset-password`, `/auth/*`, `/privacy`, `/terms`, `/security`, `/robots.txt`); everything else redirects to sign in, `/signup` redirects to `/signin`, a signed-in account that is not on the list is signed out and sent to `/signin?private=1`, and missing Supabase settings fail closed. `getAuthenticatedUser` and the auth callback refuse accounts that are not on the list. Supabase sign-ups stay off. To add a login: Supabase **Authentication > Users > Add user**, then add the email to `ALLOWED_EMAILS`.
- **Not indexed:** `app/robots.ts` disallows everything, the root metadata sets `noindex, nofollow` (canonical removed), the Worker sets `X-Robots-Tag: noindex, nofollow` on every host, and `app/sitemap.ts` is deleted.
- **Removed:** pricing, guides, changelog, the shared deck page `/d/[slug]`, `/signup`, `/api/waitlist`, `/api/billing/*` (including the Stripe webhook), `/api/referrals/*`, `/api/email/welcome`, `/api/ai/flashcards`, `/api/flashcard-decks/*`, the Flashcards and Study pages, the `create_flashcards` chat tool and research action, flashcards in project chat context, the welcome email and its trigger, tip and nudge emails, `lib/stripe.ts`, `lib/billing.ts`, `lib/plans.ts`, `lib/tier.ts`, `lib/ai-usage.ts` (no more AI quota or `reserve_ai_usage` calls), `lib/referrals.ts`, `lib/slug.ts`, `lib/flashcards.ts`, `lib/guides.ts`, `lib/changelog.ts`, and the `stripe` package. Uploads use a fixed 100 MB cap (`lib/limits.ts`).
- **Landing page:** same design, now with a sign-in call to action, no pricing, waitlist or Pro, and everyday examples (a lease, a cover letter, renters insurance, travel) in place of the biology coursework. Legal pages drop Stripe, payments, the waitlist and flashcards.
- **Email:** `lib/lifecycle-emails.ts` sends only the weekly summary (messages, notes and files from the past seven days), once per Monday-keyed week, to allowed accounts with `profiles.lifecycle_emails` on. The Settings toggle is now **Weekly summary**; the owner turned it on November 19. The first send is logged as `weekly_digest_YYYY-MM-DD` in `lifecycle_email_log`; check it after the next 14:00 UTC run.
- **Database:** `supabase/migrations/20261119000000_private_personal_ai.sql` drops the `projects_plan_limit` and `decks_plan_limit` triggers, the anonymous deck and card read policies, and the browser insert policies on `pro_waitlist` and `support_requests`. It changes no rows: decks, cards, waitlist and support data stay. The owner applied it in the Supabase SQL Editor on November 19; it is not in tracked migration history (see the database caution in `AGENTS.md`).
- **Stripe:** retired November 19. The owner cancelled subscriptions, deleted the webhook endpoint, and deleted the `STRIPE_*` Worker secrets.
- **Accounts:** on November 19 the owner deleted the only two other Supabase accounts (both inactive), by their own action. The owner's account is the only one, and `ALLOWED_EMAILS` holds its sign-in email.
- **Tests:** `e2e/public.spec.ts` is replaced by `e2e/private.spec.ts`. The fake test account is the only allowed email in `playwright.config.ts`. The quota and flashcard tests are removed.

## Cloudflare production hosting (November 18)

Production traffic for selrano.com and www.selrano.com now runs on the paid Cloudflare Worker `selrano`. Supabase still hosts the same accounts, database and private files. Namecheap remains the registrar. All 11 DNS records were compared before delegation. Only the two website records are proxied. Cloudflare's HTTPS certificate covers both hosts. The apex redirects to www with HTTP 308, preserving paths and queries.

- Production credentials are encrypted Worker secrets. The owner signed in at the Worker address. A live Exa search returned PS5 prices with retailer citations, a harmless uploaded text file yielded its expected contents in chat, and signed-in billing loaded with its action enabled. No purchase or email was sent. The local Workers suite passed 77 tests with three account-dependent skips.
- The owner approved immediate retirement after both jobs passed a local simulation. Both website records are now proxied A records with the originless address 192.0.2.0. The Vercel project was deleted and returned 404 on verification. Live HTTPS, the apex redirect, sign-in, static assets, and protected routes passed before and after deletion. See [Cloudflare hosting](CLOUDFLARE.md) for release and rollback procedures. The public Worker test address requests no search indexing.
- Workers Builds is connected to main on osjr13-oss/workspace with the three public build settings and the OpenNext build and deployment commands. Vercel reported zero jobs on the cutover deployment. The Worker schedule configuration runs grounded-history at 13:00 UTC and lifecycle-emails at 14:00 UTC daily. Verify each job in Worker logs after its scheduled time.
- Worker logs are now kept (`observability` in `wrangler.jsonc`), so errors and the daily jobs can be searched later instead of only watched live. Cloudflare's dashboard provides traffic statistics. The signed-in verification created one test chat and the sample file hosting-check.txt in the owner's workspace.

## Exa web search (November 17)

The owner selected Exa to replace Tavily and confirmed saving the server-only `EXA_API_KEY` in Vercel Production. `EXA_BASE_URL` is for offline tests.

- `lib/web-search.ts` sends public subject terms to Exa Search in `auto` mode and requests five ranked results with up to 1,500 characters of highlights per page. Exa's documented result format has no numeric relevance score. The adapter requires a usable passage and retains the URL, recency, duplicate, news diversity and low-value page filters.
- News uses Exa's news category. Date-limited searches send the earliest publication timestamp. The existing bounded retry and citation behavior are preserved.
- Checked research reads up to three selected public URLs in one Exa Contents request. Only matching URLs with returned page text qualify as page evidence. The existing quote validation, timeouts and unavailable-source handling still apply. Existing saved citations keep their original links.
- The privacy policy, terms, setup check, and offline provider fixtures now use Exa.
- The owner reported a PS5 price question and a US follow-up both yielded questions instead of prices. The router now requests retailer listings without a publication-date cutoff, defaults to new US listings, and retries a skipped price lookup on the other chat provider. The answer prompt asks for model, seller, currency, price and a citation. An offline regression exercises the reported wording and a country-only reply with a simulated listing.

Local validation passed typecheck, lint, the production dependency audit, production build, punctuation scan, and diff check. The final end-to-end suite passed 77 tests with three account-dependent skips. A real routing check selected general web search without a publication cutoff for both “what are PS5 prices looking like?” and the “US” follow-up. All local Exa calls used fixtures because the key was configured in Production.

## Faster chat and web answers (November 12)

The owner found replies slow and web answers generic. Code review found every message waited on a GPT routing call before anything streamed, and every web answer ran four sequential GPT calls (selection, private draft, review, optional action) plus page extraction before showing anything (about 32 seconds in an October replay). **Owner decision: "Fast, but check serious topics."**

- **Router on Groq:** `assessResearch` (`lib/research.ts`) now calls Groq's background model (`groqBackgroundModel()`, gpt-oss-20b, low reasoning) through `streamGroq(..., { background: true })`. If Groq is unavailable or returns invalid output, it falls back once to GPT within the same 8-second cap. Same prompt, validator and `researchRequired` conflict check; routing still fails closed.
- **Two web paths.** The router's `consequential` flag (health, legal, finance, education deadlines or eligibility) picks the path:
  - *Everyday* (`runQuickResearch`): one Tavily search, then the answer streams immediately from `streamChatWithTools` with the numbered sources in a system message. Sources are sent to the page first so citation badges work while text streams. **There is no private draft or evidence review on this path**; the prompt forbids generic summaries, requires specific facts, dates and numbers with `[N]` citations, and tells the model to say plainly when the sources do not answer. A requested note or deck is planned once from the streamed text (`planResearchAction`) and executed once by the route.
  - *Consequential* (`runResearch`): unchanged checked flow (selection, extraction, private draft, review, evidence validation). Its draft prompt now also asks for concrete facts, dates and numbers.
- **Tavily** (`lib/web-search.ts`): `search_depth: "fast"`, `chunks_per_source: 3`, `max_results: 5`, `include_answer: false`, `include_raw_content: false`, published dates kept. Snippets are up to about 1,500 characters because the chunks are now the evidence. Results with a relevance score of 0.45 or below, or no score, are dropped (`MIN_SOURCE_SCORE`); if nothing survives, the reply is the existing "couldn't find relevant sources" message. The `[research]` log line now records `path` and `droppedSources`.
- **News and recency (same day, after the owner hit a bad answer):** asked for "today's biggest stories", the general web search returned October news-summary pages and the reply explained they were stale. The router now also returns `topic` (`news` or `general`) and `freshness` (`day`, `week`, `month`, `any`). News questions search Tavily's news index (`topic: "news"`) with `time_range`; if a "day" search finds nothing usable, the quick path widens once to "week" (at most two searches). The checked path uses the same freshness on its first search. The quick-answer rules forbid talking about "the sources provided", "briefings" or how the information was found, and ask for the newest developments with their dates.
- **Follow-up reliability fixes (same day, after inspecting production logs and database rows):**
  - **Normalized RFC-2822 dates and dropped stale articles (`lib/web-search.ts`):** Tavily's news index returns RFC-2822 dates such as `"Mon, 22 Dec 2025 21:08:01 GMT"`, so `publishedAt.slice(0, 10)` previously stripped the year (`"Mon, 22 De"`) and hid that an article was from 2025. `normalizePublishedDate` now converts valid dates (or `/YYYY/MM/DD/` URL paths) to `YYYY-MM-DD`, and `isStaleForRange` drops articles older than the requested `day` (3 days), `week` (10 days), or `month` (40 days) window even when Tavily re-crawled them recently.
  - **Filtered SEO headline roundups, section fronts, and single-site news floods (`lib/web-search.ts`):** `isLowValueResult` drops bare `/section/`, `/category/`, `/tag/`, `/page-N` navigation pages, `amp_videoshow` stubs, and `school-assembly-news` / `audio-briefing` roundup spam, and `topic: "news"` caps results at 2 per domain so one blog cannot fill all slots.
  - **Stopped unnecessary `clarify` loops, forced `consequential: false` on news, and rewrote broad news queries (`lib/research.ts`):** `assessment` forces `consequential = false` when `topic === "news"` so news questions never fall into the 20-second checked path. `assessResearch` defaults general questions without a country or date to the US and current date instead of asking for clarification, prevents back-to-back `clarify` turns when the user answers a previous question, and rewrites generic "top news / biggest stories today" queries to `"Reuters AP BBC major US world news government economy"`. If a timed or news quick search still finds nothing, `runQuickResearch` widens once to the general web.
  - **Reduced false refusals on the checked path (`lib/research.ts`, `components/chat-message.tsx`, `app/api/ai/chat/route.ts`):** `validateReview` normalizes curly quotes, dashes, and markdown formatting when checking quotes against source text, expands grouped valid numeric citations (`[1, 2]` to `[1] [2]`) while still rejecting invalid markers (`[1, 99]`), and `runResearch` passes only extracted `page` sources to `research_draft` when `consequential` is `true` so the draft cannot cite an unextracted search excerpt when a full page succeeded.
- **GPT reasoning** defaults to `low` for every call (`lib/openai.ts`); set `OPENAI_REASONING_EFFORT` (for example `medium`) in the Worker's Variables and Secrets to trade speed for depth. `stream: true` was already on.
- The dead `web_search` case in `executeTool` was removed; Tavily is only ever called by the backend, never as a model tool.
- `EVERYDAY_ANSWER_GUIDE` asks for specific facts, names, dates and numbers over general statements.
- Tests: new offline cases cover the fast path (one search, no draft or review, sources before the first word, citations persist and survive reload, Stop keeps the shown words and their sources), the Tavily request body, the score filter, Groq routing with GPT fallback, and the low reasoning default. Existing checked-path tests now run as consequential questions. Real OpenAI, Groq and Tavily were not called from the sandbox; real answer speed and quality need the owner's spot checks.

## Pill badges removed, privacy and context refresh (November 5)

- **No pill badges** (owner decision): every small rounded label is gone from the site and the app. The hero "New accounts open soon" pill, the "Founding price" badges, changelog tags, demo status chips, note counts, file details, flashcard progress, the billing plan badge and loading states are plain text now, and the `.status-pill` class is deleted. The rule is in `AGENTS.md`, `DESIGN_SYSTEM.md` and `design-qa.md`; do not add pills back.
- **Privacy policy** (`app/(legal)/privacy/page.tsx`, updated November 5): names OpenAI as the primary chat provider (requests sent with storage off) and Groq for the fallback, flashcards, transformations, memory and image text; adds Stripe (payments, no card numbers stored, subscription status kept) and Resend; lists the real upload types; mentions cookieless Vercel Web Analytics; and drops the stale "no paid features" line, the support-request line and the CCPA "email above" reference. The Security page adds that payments go through Stripe.
- **Context files refreshed:** `README.md`, `AGENTS.md`, `DESIGN_SYSTEM.md`, `design-qa.md` (now a current UI checklist; the July chat screenshots it pointed at were deleted), `docs/CHAT_QUALITY.md`, `docs/SELRANO_AI_TRANSFORMATION.md`, `docs/SETUP.md`, `.env.example` (health-app wording removed), `docs/FEATURE_IDEAS.md` and `docs/OPERATIONS.md` (Supabase email template colors follow the redesign; re-pasting them is optional).

## Redesign and waitlist (November 4)

The owner asked for sweeping changes to the landing page and UI. Built on branch `claude/intelligent-johnson-adtfsx` for review first (owner's choice, because pushes to `main` deploy production and there are no previews), then fast-forwarded to `main` once approved.

- **Design system:** "editorial calm". Inter and Newsreader now load through `next/font` (the old Plus Jakarta Sans was named in CSS but never loaded, so everyone saw a system font). Paper surfaces replace glass blur, the logo navy `#1b2d50` is the single accent, and headings dropped from weight 800. See `DESIGN_SYSTEM.md`.
- **Landing page (`app/page.tsx`, `components/marketing/*`):** materials-first pitch, a looping product demo (`hero-demo.tsx`: an answer streams with numbered citations while the cited passage is highlighted), formats, How it works, four feature rows, privacy band, pricing teaser, FAQ, and a final waitlist. Every claim was checked against the code and the legal pages; keep it that way. The cursor spotlight components were removed.
- **Waitlist:** sign-ups stay closed, so the old "Get started free" CTAs (which led to a dead end) are now a waitlist form. `POST /api/waitlist` validates the email, rejects placeholder domains, rate-limits by IP (`waitlist.join`, 6 an hour), and upserts into the existing **`public.pro_waitlist`** table with `source = 'signup_waitlist'` through the service-role client. A valid email always gets `{ ok: true }`, so the endpoint does not reveal who is on the list. The owner confirmed `pro_waitlist` exists in production before the merge. If it is ever missing, write one idempotent migration matching `supabase/migrations/007_pro_waitlist.sql`; do not run old numbered files. Export the list from that table filtered by `source`. The privacy page now mentions waitlist emails.
- **Routes:** pricing, guides, changelog and shared decks moved to the `app/(marketing)` route group (wide layout); terms, privacy and security stay in `app/(legal)` (reading layout). URLs did not change. Both share `components/marketing/site-header.tsx` and `components/site-footer.tsx`.
- **Auth pages** share `components/auth-frame.tsx`. `/signup` keeps the "Sign-ups are closed" heading and now carries the waitlist form. Signed-out Pro checkout goes to `/signin?next=/pricing` instead of `/signup`.
- **App:** new dashboard layout, serif page titles, refreshed empty states, chat empty state with icons, ink citation markers. Flashcards form rows now wrap on phones. All accessible names the tests rely on are unchanged.
- **Share image:** `app/opengraph-image.tsx` renders the headline in Newsreader (fetched at build; it falls back to the default font if the fetch fails).
- **Referrals hidden:** the Settings "Invite classmates" card is not rendered while sign-ups are closed (owner decision, November 4), because its free Pro month cannot be earned. `components/referral-section.tsx` and `/api/referrals/*` are unchanged; render `<ReferralSection />` in `app/(app)/settings/page.tsx` again when sign-ups reopen.
- **One temporary preview:** the owner reviewed this branch on a Vercel preview by adding the branch to `git.deploymentEnabled` in `vercel.json`. The exception was removed in the final commit, so only `main` deploys again, and production built a SHA that had never been previewed.
- **Branch skipping confirmed:** before that exception, the owner saw no Vercel build for the branch, which confirms `vercel.json` skips every branch except `main`.

## Workspace restored and reopened (October 21)

The owner tried turning Selrano into a personal health app on October 21 (commits `778017d` to `ee34593`), then dropped the idea the same day and asked to go back to the study workspace and open it to the public again.

- **Code:** restored to the workspace at tag `archive-workspace-v2` (`2c87414`), with one change kept: **OpenAI GPT is the primary AI** (the owner prefers GPT), with Groq as the fallback, exactly as in commit `4120d7e`. Claude is no longer used. `lib/openai.ts` streams the Responses API with `store: false`; it was checked against the real API on October 21 (streaming, tool calls, tool continuation). `OPENAI_API_KEY` is set in Vercel Production.
- **Public again:** the `ALLOWED_EMAILS` allowlist (`lib/access.ts`) is removed. The landing page, pricing, guides, changelog, the sign-up page and shared decks are open; robots.txt allows public pages and the `noindex` tag is gone. App pages still require sign-in. `ALLOWED_EMAILS` in Vercel is now unused and can be deleted.
- **Sign-ups stay closed** (owner decision, same day): the pages are public, but **Allow new users to sign up** stays off in Supabase. `/signup` shows "Sign-ups are closed" with a sign-in link, and sign-in has no Create account link. To reopen sign-ups, turn the Supabase switch on and restore the sign-up form from git history.
- **Health app leftovers:** the health tables (`health_profiles`, `daily_targets`, `weight_entries`, `foods`, `food_entries`, `saved_meals`, `food_days`, `food_estimates`), `chat_messages.cards`, `user_limits.ai_allowance_override` and the `meal-photos` bucket remain in production, empty or unused; their migrations stay in `supabase/migrations` because production history records them. `reserve_ai_usage` now honors `user_limits.ai_allowance_override` (null for everyone); otherwise it is unchanged (20 a UTC day on Free, 500 on Pro). The health app code is in git history, and the unfinished meal-estimate work is in a local git stash on the owner's Mac.
- The workspace's file-reading dependencies (`pdf-parse`, `mammoth`, `tus-js-client`) are back, with the same three accepted moderate advisories.

## Provider restoration (October 21)

> Superseded the same day: OpenAI GPT became primary chat with Groq as fallback (see "Workspace restored and reopened"). Kept as history.

The owner reports their Google account is unusable and explicitly authorized restoring Claude primary chat, Groq fallback/background/OCR, and Tavily research, keeping inline citations without the Sources footer. The exact-source evidence validation and citation-format repair from `d96e4c0` are restored. No Gemini API calls remain. Existing Google-grounded replies retain attribution, history exclusion and the owner-approved expiry cleanup. No stored data or local credentials were removed. The owner requested pushes without another confirmation and will handle post-push deployment verification.

Local restoration validation: typecheck, lint, production build, high-severity dependency audit, punctuation scan and diff check passed. The full offline run passed 61 tests with three credential-dependent skips; two cases passed on targeted rerun after correcting an obsolete footer assertion and a transient Playwright trace-cleanup failure (63 distinct passing cases). No post-push deployment verification, per owner request.

## Gemini migration (October 21, superseded by restoration)

The owner approved Gemini as the only AI provider, explicitly chose Google Search grounding and its display/verification rules over the prior independent quote-review pipeline, and approved automatic expiry of new Google-grounded assistant replies within two years. These decisions supersede the earlier Claude/Groq direction for the next release. The owner explicitly authorized pushing this migration despite the known Google billing/quota blocker, and requested automatic pushes after validation for future completed work. Production changes when the deployment succeeds.

- `lib/gemini.ts` uses Google's native GenerateContent API with `gemini-3.6-flash` by default, supported by the current official model documentation. Ordinary chat streams. Tool continuations preserve signed parts in memory without displaying or persisting thinking. HTTP capacity failures can retry once on Gemini, within the original deadline; there is no fallback to another provider. Interrupted streams preserve partial text and report interruption. Completion and structured helpers, memory, transforms, flashcards, and image reading all use Gemini. Structured outputs retain application validators. No SDK/dependency was added.
- Google research receives only the assessed public query, not private project/file context. Assessment retains ordinary/search/clarify routing, a sensitive-query guard, and its 8-second budget inside the 45-second research budget. Gemini makes the search queries; unlike Tavily, search count is provider-controlled rather than capped at two. Broad briefings explicitly search major security/technology alerts and rank by scale, urgency and practical impact. This is instruction-level ranking, not a measured guarantee of story coverage.
- The old private draft/extract/quote-review pipeline is removed. `groundAnswer` requires searches, source links, valid matching support spans, at least one source mapping per substantive paragraph, and the required Search Suggestions HTML. Missing/invalid metadata withholds the complete answer. UTF-8 and character offsets are checked against segment text. Returned prose is not rewritten; only metadata-derived inline markers are attached. Unicode em dashes in grounded prose fail closed. This checks citation integrity and coarse coverage, not factual truth or exact source quotes; it must not be described as the old evidence validator or a guarantee that every claim is supported.
- Inline citation badges remain. The Sources footer is removed for all replies. Google's required Search Suggestions are displayed in a sandboxed, script-free iframe with restricted CSP, including on reload. Do not hide that attribution behind a menu. Grounded replies are excluded from subsequent model history, with a neutral placeholder, and cannot automatically become notes/decks or be rewritten. User-owned materials retain normal transformations. Users can manually copy individual displayed answers.
- The owner-approved daily `/api/cron/grounded-history` cleanup uses `CRON_SECRET` and server-only admin access. It deletes only assistant rows with `research.groundingProvider=google`, created on/after October 21, 2026, within the last day of their two-year window. It does not touch user turns, legacy replies, files, notes or decks. No production cleanup or schema mutation was run. Ensure the cron secret is set and monitor failures before releasing; an outage could delay expiry.
- Optional legacy OpenAI embedding calls are replaced by Gemini `gemini-embedding-001`, 1536-dimensional normalized vectors. New uploads use Gemini embeddings. Semantic matches from another model are filtered out; existing files remain accessible through full-text/fallback retrieval. Existing vector data is not deleted or blindly re-embedded, and no schema changes were made. Candidate ranking still happens in the existing RPC before incompatible rows are discarded, so mixed old vectors can reduce semantic recall.
- Use a billing-enabled Google project and a server-only `GEMINI_API_KEY` in `.env.local` and Vercel Production. Defaults and setup documentation were updated. Old Claude/Groq/Tavily keys are preserved locally but unused. `GEMINI_BASE_URL` is for offline tests only. Google grounding retains prompts and outputs for 30 days under its separate terms. Provider disclosures now reflect Google.
- Validation: production build, typecheck and lint passed. Production dependency audit passed at high; the three previously accepted moderate mammoth-chain advisories remain. The final full offline suite passed 57 tests with three credential-dependent skips, including action/embedding/cron-access and provider-unavailability cases. Offline tests cover native transport, signature replay, partial output, structured validation, OCR, grounding metadata rejection, UTF-8 citations, inline source persistence and scoped retention. The owner added the local Gemini key. A real model-list call authenticated successfully. Gemini 3.8 streaming/generation returned timeouts, 429 and 503; Gemini 3.6 returned a normal answer and streamed successfully, so 3.6 is the default. Real routing correctly identified broad news versus a focused PHP question. Google Search grounding returned 429 RESOURCE_EXHAUSTED with a request to check plan/billing details; the app correctly returns unavailable rather than unsupported evidence. Chrome inspection confirmed Selrano Workspace is on Free tier; AI Studio reports the selected billing account inactive or unsupported, and Cloud Console identifies it as closed with no linked projects and a disabled Reopen button. No billing settings were changed. Actual news quality, source coverage and grounding display remain unverified until that project quota is resolved. No production smoke test is claimed. Local release checks passed; complete the remaining real news/tool/OCR checks before pushing.

References: [Google model catalog](https://ai.google.dev/gemini-api/docs/models), [native grounding and citation format](https://ai.google.dev/gemini-api/docs/generate-content/google-search), [Google API terms](https://ai.google.dev/gemini-api/terms).

## Research repair (October 21)

The owner's public news question reproduced a blanket refusal despite retrieved evidence. The reviewer returned several matching supporting passages but omitted inline citation numbers from every answer part. A separate replay returned truncated JSON during Claude's review. These were formatting/transport failures, not proof that every retrieved fact lacked evidence.

- `lib/research.ts` now appends missing inline citation markers from each part's validated evidence. The reviewed wording is unchanged. Existing invalid or malformed citations, invented markers, absent or non-matching quotes (including stitched quotes with ellipses), and consequential claims without page evidence are still rejected. Unsupported parts remain withheld while independently supported parts survive.
- Invalid JSON from Claude can use the existing Groq fallback once within the original deadline, with the same inputs and without repeating search or extraction. The fallback undergoes the same schema and evidence checks. A syntactically complete review that fails evidence validation is not retried. No unreviewed draft is displayed or saved.
- Real-provider replay on October 21 returned seven cited points and withheld four parts with unmatched supporting quotes, using one search and three extraction attempts in about 32 seconds. The replay used only the public question and sources and wrote nothing to customer accounts. This demonstrates recovery from the refusal; it does not establish comprehensive news coverage, source independence, or factual correctness of every report. The model also echoed a generic limitations placeholder, so source selection and presentation still warrant broader quality evaluation.
- Owner approved release on October 21 after local validation. Released as `d96e4c0`; GitHub Actions run `39630538010` passed. During a reported GitHub deployment-hook outage, the exact commit was deployed manually through Vercel (`8XG493xuJN1yNEsPeWZVhASULq8b`). A synthetic production news reply returned four cited paragraphs and survived reload. No database migration, provider change, or search-budget increase.
- Validation: typecheck, lint, production build, production dependency audit at high, punctuation scan and diff checks passed. Full offline suite: 63 passed, three credential-dependent skips. New cases cover citation attachment, malformed/fabricated citations, non-matching quotes, excerpt-only consequential claims, incomplete-JSON fallback, unchanged deadlines and retrieval budgets, and browser persistence. The three previously accepted moderate dependency advisories remain.

## Everyday answer guidance

The owner wants everyday explanations, research and decision support without assumed technical or academic knowledge. `lib/chat-guidance.ts` now supplies shared plain-language and decision guidance to ordinary replies and research drafting/review. Recommendations should state their reasons and conditions, without presenting judgment as a proven fact. Research failure messages explain what could not be checked and give a practical next step. Evidence validation and search budgets are unchanged. See `docs/CHAT_QUALITY.md` for real-provider acceptance questions and the limits of offline validation; real-provider evaluation of this guidance remains pending.

Local validation: typecheck, lint, production build, production dependency audit at high, punctuation scan and diff checks passed. The offline suite passed 56 tests with three credential-dependent skips, including failed-search recovery and the existing evidence-rejection checks. No live provider credentials were available; these results do not validate real answer quality or deployment completion.

## Everyday web research (October 15)

The owner approved automatic, bounded web research inside ordinary chat, with the existing providers and no separate mode. This supersedes the earlier snippet-only `web_search` tool behavior.

- `lib/research.ts` assesses the recent conversation before answering. Explicit search, changing information and consequential external-fact questions require search. Missing material institution, jurisdiction or date prompts one clarification. Assessment errors fail closed with an explicit message. Ordinary writing, supplied-material questions and stable explanations keep normal streaming after this compact assessment.
- One 45-second signal covers assessment, retrieval, private draft, evidence review and provider fallback. Assessment also has an 8-second ceiling. No workspace writes run inside research retries. Explicitly requested note/deck output is prepared from the reviewed answer and executed once outside the provider retry path, after a Stop check.
- Tavily stays in place. One basic query returns up to five candidates. Selection prefers primary/applicable sources and may request one targeted gap query. A single extraction batch attempts at most three source pages. The second query never increases the extraction budget. Source text is untrusted evidence. Queries contain public subject terms, with a sensitive-pattern guard. The server never directly fetches candidate URLs.
- `lib/web-search.ts` returns typed unavailable/timeout/no-results/inaccessible outcomes. Missing credentials never turn into an empty successful search. Publication/update dates are Tavily estimates when available, otherwise null. Retrieval timestamps are separate. Publication date-only values display in UTC so a local timezone cannot shift them to the previous day; retrieval times display locally. The browser regression runs in America/New_York. `TAVILY_BASE_URL`, like the model base-URL overrides, exists only for offline tests and must not be configured in Production.
- The answer is drafted privately, then reviewed once for claim support, references, dates, applicability and disagreements. The review returns independently supportable answer parts, each with exact display text and supporting source quotes. Only parts whose IDs and quotes pass validation are joined for display, without regenerating or rewriting them. Failed parts are withheld with a material limitation while supported parts remain available. Code rejects invented citation IDs, links, non-matching evidence quotes, empty claim ledgers and consequential claims backed only by search excerpts. Display text may paraphrase source facts, but supporting quotes must match the source. A missing quote, fabricated ID or failed page requirement invalidates that answer part. A rejected review withholds the unreviewed answer. This is a model-assisted evidence check, not a correctness guarantee.
- Only the reviewed text enters the existing JSON-lines stream and client pacer. Progress uses `Searching sources` and `Checking the answer`. The optional `research` event supplies consulted sources, status, budgets and limitations. Numbered references remain compatible. Expandable source details show title/domain, relevant passage, page-content vs search-excerpt origin, estimated publication/update date and retrieval time. No confidence percentages or verification badges.
- Nullable `chat_messages.research jsonb` persists consulted sources and limitations, including unsuccessful source checks. Existing citations JSON accepts optional evidence/date fields, and older messages remain unchanged. Focused migration `20261015193923_everyday_research_evidence.sql` was applied through the Supabase connector after inspecting live columns/history. Confirmed nullable JSONB, recorded migration and existing RLS. No historical migrations were replayed.
- Stop detection now locates the first assistant reply after the original turn's boundary, rather than only the newest message. An immediate follow-up cannot cause the stopped generation to save a second answer or execute its requested research action. The server enriches the stopped message with its own source metadata without replacing the visible partial text.
- One chat turn still reserves one Selrano request allowance. Research logging records duration, attempted search/page counts, consulted-source count, outcome and fixed fallback category without prompts, queries, source text or secrets. Groq error bodies remain available privately for malformed-tool recovery but are no longer included in exception messages/console inspection.
- Offline fixtures cover routing, contextual follow-ups, clarification, unsupported draft claims, fabricated IDs/quotes, old/conflicting sources, extraction/credential failures, deadline cancellation, source injection, search/page budgets, provider fallback, one quota reservation, reload persistence, progress-before-text, Stop and exactly-once note creation. Fixed evidence validates the controller contract, not real-world factual accuracy. A real-Claude replay of public NASA passages caught an overly strict claim-span check; the corrected check accepts supported paraphrases while still rejecting fabricated quotes/IDs and missing evidence. A second public replay caught a fabricated quote in an incidental statement, leading to independently validated parts so supported portions survive. The final NASA replay selected one direct primary page and produced a concise supported answer in about 6.5 seconds.
- Validation/release status: typecheck, lint, production audit at high, build, em-dash scan and diff checks passed. The final full offline suite passed 54 tests with three credential-dependent skips, including supported paraphrases, partial withholding, rejected missing evidence and Groq-only flashcard planning. Additional public-query privacy-guard checks passed. Initial release `7b65142` passed GitHub CI and deployed. The first live reviewed NASA question safely withheld its answer due to the claim-span false refusal described above; correction `26fb465` passed CI and deployed. Live checks returned the NASA ISS orbital period, the State Department passport-book renewal fee and a contextual passport-card follow-up, each using one search and one extracted primary page. The fee answers retained material limitations and withheld unmatched extra statements. Ordinary rewriting used the normal path (research null), and an unknown university/intake prompted one focused clarification. Source passages, origin, dates, limitations and numbered references survived reload. Legacy source chips remained unchanged. The date-only publication display also has a passing America/New_York browser regression to prevent previous-day timezone shifts. Local Claude correctly routed three public questions to research and explicitly withheld answers because this machine has no Tavily key. Existing production Tavily connectivity was confirmed with a NASA orbit question in synthetic chat `Research release check - Oct 15` (`1dc7b2e7-7a9d-4834-8511-3d710f4414d4`). Leave synthetic chats in place.
- Supabase security advisors still report the existing public vector extension, callable authenticated SECURITY DEFINER RPCs, intentionally policy-free rate-limit table, and unavailable leaked-password protection. No policies/functions/auth settings changed in this release. See [extension advisory](https://supabase.com/docs/guides/database/database-linter?lint=0014_extension_in_public), [RPC advisory](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable), and [password protection](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection).

## Claude-first chat (October 14)

> History. Claude is no longer used: since 2026-10-21 OpenAI GPT is primary chat with Groq as fallback (see "Workspace restored and reopened"). `lib/anthropic.ts` and the Anthropic variables are gone from the code.

The owner approved Claude Haiku as the primary chat model, with Groq as fallback, and asked for better answers and a less distant conversational voice. This supersedes the earlier Groq-only decision for chat. Releases `f6dc2e3` (integration/voice), `b148f03` (workspace header), and `e6d543c` (provider diagnostics) deployed successfully and passed CI and all required local checks: 34 enabled browser tests passed, three credential-dependent tests skipped.

Real Claude checks with the owner's local key and workspace returned `claude-haiku-5-5`, streamed a coherent prose answer, accepted all four tool schemas, and completed a search-tool continuation. The key requires an explicit workspace header. The production key variable was initially misspelled (missing the final `Y`); the owner corrected it to `ANTHROPIC_API_KEY`. After deployment `232adf9`, two real live replies reported `provider: anthropic`, `model: claude-haiku-5-5`, and no fallback. The first used connected prose; the follow-up revised its advice when the user challenged the premise. The synthetic conversation is labeled `Claude release check - Oct 14`; leave it in place.

- `lib/anthropic.ts` uses the Messages API with `claude-haiku-5-5` by default (`ANTHROPIC_MODEL` overrides it), incremental SSE text, workspace/web tools, and signed thinking preserved only for tool continuations. Thinking is never shown or stored in chat history.
- `ANTHROPIC_API_KEY` is a server-only secret. The owner reports it has been added in Production and locally. `ANTHROPIC_WORKSPACE_ID` is required for a key that is not scoped to a workspace. Without a working Claude configuration, chat continues on Groq. `ANTHROPIC_BASE_URL` exists only for offline tests and must not be set in Vercel.
- Claude errors, empty replies, or a 25-second wait for first output fall back to Groq before text starts. Once text starts, a failure saves the partial reply instead of splicing in another provider's answer. Continuations keep their starting provider, with Groq fallback still available if Claude cannot begin the continuation.
- Background memory extraction, structured flashcards, transformations, and image OCR remain on Groq.
- Chat instructions emphasize substance, conversation continuity, candid judgment, warm natural prose, and formatting only when useful. Short user messages no longer teach the style profile to give shallow replies or imitate lowercase typing.
- The offline rig includes Claude scenarios for primary streaming, hidden thinking, signed tool continuation, pre-output fallback, partial failure, and persistence. Existing Groq scenarios default Claude to unavailable to retain fallback coverage.
- Legal provider disclosures now include Anthropic. No database migration or UI layout change.
- Provider diagnostics: the chat stream now reports the completed reply's provider/model and a fixed fallback category, without response bodies, customer content, or secrets. The page keeps these as `data-ai-provider`, `data-ai-model`, and `data-ai-fallback` attributes on the chat section, with no visible UI. Claude's model comes from the API; Groq's model is the configured primary (its per-model fallback is not distinguished).
- Release verification complete: all required local checks passed, GitHub CI passed, the production deployment is ready, and live provider metadata confirms Claude Haiku 5.5 without fallback on both a fresh answer and its follow-up. `ANTHROPIC_API_KEY` and `ANTHROPIC_WORKSPACE_ID` are configured locally and in Vercel Production. The owner should assess the new voice on their own conversations; automated tests do not judge answer quality. Leave all synthetic release-check chats in place unless the owner approves deletion. Automated stand-ins verify transport, not answer quality; the owner should compare the conversational voice on real questions.

## Current state

- Production: `https://selrano.com` (redirects to `https://www.selrano.com`)
- Repository: `osjr13-oss/workspace`. `main` is the production branch. The branch `claude/intelligent-johnson-adtfsx` was used to review the November redesign and is level with `main`; there are no preview deployments (see "Hosting and deploys").
- Production branch: `main`
- Supabase project ref: `ucuppqutbzbwekyxrkwr`
- AI providers: **OpenAI GPT primary chat, Groq fallback** (owner decision 2026-10-21). `lib/openai.ts` streams the Responses API with `store: false`; `OPENAI_MODEL` picks the model (see `docs/SETUP.md`). Groq defaults remain `openai/gpt-oss-120b` and `openai/gpt-oss-20b`, with background work, structured flashcards, transformations, and OCR on Groq. See "Workspace restored and reopened" and "Groq models".
- Billing: Stripe Free + Pro at founding/introductory **$6.99/month** (see `lib/plans.ts` `priceKind: "founding"`)
- Email: Resend for application mail; Supabase Auth for confirmation/reset mail
- Access: **public** again since 2026-10-21 (see "Workspace restored and reopened"). The "Private access" section below is historical.
- Support: there is **no support page, form, or inbox** (removed 2026-10-08). See "Support and contact".
- Product feature flags: **none**. Shipped capabilities are always enabled.
- Obsolete Vercel feature environment variables and `FLAGS_SECRET` were removed on July 11.
- Latest product change: the editorial redesign, waitlist and pill-badge removal (November 4 and 5, see the sections at the top). Design rules live in `DESIGN_SYSTEM.md` and the UI checklist in `design-qa.md`. On 2026-10-14 the owner moved local work to a Windows Dell laptop (cloned from GitHub main).
- The code is the **August 13 baseline** (`36354bf`) plus the changes listed under "Changes since the August 13 baseline". The September work (security scanner pivot, "Lumen 1" prototype, mobile app) is **not** in `main`; it is preserved as tags (see "History and recovery").

## History and recovery

- 2026-09-25: commit `32f773d` ("Shut down Selrano v1 and reset repository to zero") deleted the whole application and committed `node_modules`.
- 2026-09-29: `main` was restored to the August 13 state (`36354bf`) in commit `cc4140a`. The tag **`v-august-stable`** marks that known-good point; `git checkout v-august-stable` returns to it.
- Work from the other branches is preserved as tags, which never trigger deployments. Do not delete them:
  - `archive-selrano-v1` (`b6d6fc6`): the Lumen 1 thinking-partner prototype, the Selrano mobile app, and the roadmap.
  - `archive-cursor-groq-chat` (`96b6c6e`): the tip of the deleted `cursor/groq-chat-9090` branch (commit message "Build the Groq chat product"). Its contents were not reviewed; it is kept only so nothing is lost.
- 2026-10-08: the leftover remote branches (`archive/selrano-v1`, `codex/selrano-1-prototype`, `cursor/groq-chat-9090`) were deleted after the tags above were pushed.

## Changes since the August 13 baseline

- **Security:** `npm audit fix` patched the critical and high advisories (Next.js, sharp, `@xmldom/xmldom`, qs). Three moderate advisories remain (`mammoth` through `argparse` to `sprintf-js`); the only fix is a forced downgrade of `mammoth`, so they are accepted for now. CI's `--audit-level=high` passes.
- **Support removed (2026-10-08):** see "Support and contact".
- **Image uploads:** PNG, JPG, WebP, and GIF files are read by a Groq vision model (`lib/ocr.ts`, up to about 2.8 MB each). Scanned PDFs are **not** supported: Groq cannot read PDFs directly, and a PDF with no text layer is rejected with a clear message. See `app/api/files/upload/route.ts`.
- **Error reporting:** `instrumentation.ts` logs failed server requests as one `[server-error]` JSON line; `/api/client-error` receives browser crashes (rate limited) and logs `[client-error]`; `app/error.tsx` and `app/global-error.tsx` show a friendly page instead of a blank one. Search these tags in the Worker's logs (**Workers & Pages > selrano > Observability**). There is no alerting.
- **AI:** Groq-only at the time (OpenAI GPT became primary on 2026-10-21), with a streaming, rate-limit-aware request path. See "AI request lifecycle". Chat time to first word, the "no responses after a few messages" failures, and the flashing reply were all fixed on 2026-10-08.
- **Chat page:** compact orbiting-ring waiting indicator; only one reply can be in flight (Enter is ignored while busy); half-streamed Markdown is tidied; the streamed bubble hands over to the saved message without remounting.
- **Tailwind config:** `tailwind.config.ts` imports `@tailwindcss/typography` instead of calling `require`, because newer Node versions load TypeScript configs natively and `require` crashed the dev server.
- **Tooling:** Playwright tests with offline stand-ins for Supabase and Groq. See "Tests".
- **Hosting:** only `main` deploys. See "Hosting and deploys".
- **Private access (2026-10-13):** see "Private access".
- **Chat redesign (2026-10-13):** see "Chat experience".

## Chat experience

Rebuilt on 2026-10-13. Chat is the signed-in home: `/`, sign-in, the auth callback, password update, and the installed app all land on `/chats`.

- **One sidebar** (`components/app-shell.tsx`): New chat, the workspace sections, and recent chats grouped by day, with search, inline delete, and a collapse toggle. On phones it is a drawer behind the menu button. The chat page no longer has its own thread list.
- **Conversation**: a centered reading column. The header shows the chat's title with Rename and Delete. A new chat offers four starter prompts.
- **Composer**: grows with the text; attach up to four files; pick a project for a new chat (an existing chat keeps its project); the send button turns into **Stop** while a reply runs (Esc also stops). `/` focuses the box.
- **Stop** keeps the words already shown. The page calls `POST /api/ai/chat/stop`, which saves them as the reply; the generating request keeps running, sees that newer message when it finishes, and saves nothing on top. A reply stopped before any words is saved empty and shows "Stopped before replying." with a regenerate button; empty replies are left out of the model's history.
- **Tool status**: while a tool runs the page shows what Selrano is doing (for example `Searching the web for "..."`) until the first words arrive.
- **Attachments** upload into the workspace like the Files page (`lib/upload-file.ts`, in the chat's project). The chat request sends `fileIds`; their text (6,000 characters in total) goes into the prompt, and a reference to each file is saved in the user message's `citations` (marker `attachment-N`), so the message shows them after a reload. No schema change.
- **Answers**: code blocks with a copy button and highlighting (`highlight.js`, loaded only when code appears), scrolling tables, and a Sources row for web citations.
- **Smooth streaming**: Groq sends text in bursts of a few hundred characters. `lib/stream-pacer.ts` reveals it a few characters per frame instead, never slower than about 60 characters a second and never more than about 0.4 seconds behind what has arrived. Stop saves exactly what was revealed.
- **Scrolling** follows new words only while you are at the bottom; scrolling up shows a jump-to-latest button.

## iPhone app (deleted)

The owner stopped the iPhone app on 2026-10-14 and asked for it to be deleted: there is no more work on it. It never ran on a simulator or a device (installing Expo Go into the iOS 27 simulator on the owner's Mac hung).

- Removed: `mobile/`, the API's `Authorization: Bearer` sign-in path in `getAuthenticatedUser`, `/api/me`, their test, and the `mobile/` exclusions in TypeScript, ESLint, and `.vercelignore`. API routes again accept only the website's cookie session.
- Kept, because the website benefits: the Markdown tidier hides a table until its divider row is complete, and the streaming pacer uses plain `setTimeout`.
- The code remains in history at `cce338d` only for reference. Do not restart a native app without the owner asking.

## Groq models

- Checked against Groq's deprecation page on 2026-10-08: `llama-3.3-70b-versatile` and `llama-3.1-8b-instant` (shut down 2026-08-16), `meta-llama/llama-4-scout-17b-16e-instruct` and `qwen/qwen3-32b` (2026-07-17), and `qwen/qwen3.6-27b` (2026-09-14) no longer work for non-enterprise accounts. `SHUT_DOWN_MODELS` in `lib/groq.ts` makes a stale environment value fall back to the default instead of failing. Add to that list when Groq announces more: https://console.groq.com/docs/deprecations
- `qwen/qwen3.8-27b` (vision) is listed as a preview model and may change. `openai/gpt-oss-120b` and `openai/gpt-oss-20b` are listed as production models.
- Groq enforces request and token limits **per model**. That is why the fallback and background models differ from the main one, why prompts are kept small, and why a rate-limited main model hands over to the fallback at once.
- Chat answers on gpt-oss models are sent `reasoning_effort: "medium"` (owner decision, 2026-10-13, for smarter answers; set `GROQ_REASONING_EFFORT` to `low` or `high` to change it) with room for 4,096 completion tokens, since hidden reasoning counts toward that limit. Background work (memory extraction, structured output) stays at `low`. Reasoning is never shown (`include_reasoning: false`). gpt-oss models do not support parallel tool calls.
- Model decision (owner, 2026-10-21): **OpenAI GPT primary, Groq fallback**. Claude is no longer used and Gemini models remain ruled out. Do not add another provider without the owner asking.
- `GROQ_BASE_URL` overrides the API address. It exists for the offline tests; do not set it in production.

## Hosting and deploys

- Cloudflare Worker `selrano` (since November 18; Vercel is retired and its project deleted). Workers Builds builds and deploys every push to `main`; non-production branch builds are off. Build, release, rollback and recreation steps are in [Cloudflare hosting](CLOUDFLARE.md).
- Check a release under **Workers & Pages > selrano > Deployments** for the matching commit, then open the live site. Roll back by selecting a known-good version there.
- Server credentials are encrypted Worker secrets under **Settings > Variables and Secrets**. Only the three public settings are build variables.
- `observability` is enabled in `wrangler.jsonc` so Worker logs (including `[server-error]`, `[client-error]`, `[chat] reply`, and the daily jobs) are stored and searchable under **Observability**.
- CI (GitHub Actions, Node 22) runs typecheck, lint, the production dependency audit at `high`, the Worker build, and (as a parallel `e2e` job since November 18) the offline Playwright suite. A failing run saves its traces as the `playwright-results` artifact for seven days. The development machine used Node 26, so keep both in mind.

## Private access (October 13 to 21, ended)

The owner decided on 2026-10-13 to keep Selrano private while the product is reworked.

- `lib/access.ts` reads `ALLOWED_EMAILS` (comma-separated, case-insensitive). Empty or missing lets **nobody** in. The owner set it in Vercel Production and turned off Supabase signups on 2026-10-13.
- `middleware.ts`: a session for an account that is not on the list is signed out and sent to `/signin?private=1`. Without an allowed account, only `/signin`, `/reset-password`, `/auth/*`, `/privacy`, `/terms`, `/security`, and `/robots.txt` open; everything else, including `/`, redirects to sign in. A signed-in visit to `/` goes to the app.
- `getAuthenticatedUser` (`lib/supabase/server.ts`) treats a non-allowed account as signed out, so every API route refuses it with 401. Stripe and cron webhooks do not use it and are unaffected.
- `robots.txt` disallows everything and every page carries `noindex`. The sign-in page has no "Create account" link.
- **Limit:** pages read and write Supabase directly from the browser under row-level security. Someone who creates an account through the Supabase Auth API could still store rows in their own empty workspace (never anyone else's). To close that, turn off **Allow new users to sign up** in Supabase Dashboard > Authentication > Sign In / Providers. Re-enable it before reopening.
- **Reopening:** drop the allowlist check in `middleware.ts` and `getAuthenticatedUser`, restore `app/robots.ts` and the `robots` metadata in `app/layout.tsx`, put the "Create account" link back on the sign-in page, and restore the public-page tests in `e2e/public.spec.ts` (all in the commit that introduced `lib/access.ts`).

## Support and contact

- Removed on 2026-10-08: `/support`, `/help`, the support contact form, `/api/support/contact`, the support email in footers and email footers, the Settings "Help & support" panel, and the welcome email's "reply to us" line. `SUPPORT_INBOX` and `NEXT_PUBLIC_SUPPORT_EMAIL` are no longer read and can be deleted from Vercel.
- Still in the database: the `support_requests` table and its history. Migrations were left unchanged.
- The Privacy, Terms, and Security pages state that Selrano does not currently offer a public email address and that a contact channel will be published. A privacy policy normally needs a contact method: when one exists, update `app/(legal)/privacy/page.tsx`, `terms/page.tsx`, and `security/page.tsx`, and reword the "Respond to your support requests" line in the Privacy page's data-use list.
- Check once: the Supabase Auth email templates (pasted into the Supabase dashboard from `docs/OPERATIONS.md`) used to link to `/support`, which is now a 404. Make sure the live templates no longer contain that link.

## Product positioning and UI direction

- Position Selrano as a calm AI workspace for a user's own materials: projects, notes, private uploads, grounded chat, quick transformations, flashcards, and review.
- Do not let the homepage or onboarding revolve entirely around flashcards. Flashcards are useful, but Selrano should not read like a Quizlet competitor.
- The preferred public framing is materials first: gather source material, work with context, then review what matters.
- Avoid generic emoji-style decoration or low-effort visual shorthand in product and marketing UI. Use restrained text structure and intentional icons only when they clarify an action, navigation item, or status.
- Visual design follows `DESIGN_SYSTEM.md` (editorial calm, November 2026): warm paper, the logo navy as the only accent, Newsreader titles, Inter interface text. No pill badges or status patches anywhere; labels are plain text. Check UI changes with `design-qa.md`.
- Keep the Selrano name across the product, domain, and email. Do not revive the imported product's previous brand.
- Public pricing and acquisition pages should sell capability and outcomes without advertising exact AI message allowances. Authenticated billing may still show current usage and limits.
- Chat presentation should feel calm and premium: navy-tinted user prompt cards, borderless editorial assistant prose with ink citation markers, visible response actions, and the compact orbiting-ring indicator while waiting.
- Never use the Unicode em dash character in user-visible copy, stored chat content, citations, lifecycle email content, or AI output.

## Confirmed production journeys

The July 10 authenticated production audit confirmed:

- authentication and protected routes
- project creation
- note creation and persistence
- project-aware AI chat
- normal AI chat streaming through repeated incremental UI updates
- authenticated AI workspace actions with streamed confirmation
- signed resumable TXT upload, extraction, and ready status
- AI flashcard generation from an uploaded file
- manual flashcard creation
- study review persistence through `record_study_review`
- Free-plan usage counters
- logout and protected-route redirect

Test content remains clearly labeled under **`E2E Launch Check — Jul 10`** and **`E2E AI Action Check — Jul 10`**. Do not remove it without owner approval.

On 2026-10-13 the owner confirmed by hand on the live site that chat is faster and more reliable after the October 8 changes, and that a web-search answer came back correct. Later that day the owner used the redesigned chat live ("it's better") and asked for smoother streaming and a smarter model; both shipped (`686a433`, `b964040`) but have not been confirmed by the owner on the live site yet. That was a manual check; the automated tests run against offline stand-ins, not production.

## Launch-hardening work deployed

- Ownership validation was added across project-linked records and AI routes.
- Free project/deck limits are enforced transactionally in Postgres.
- Study reviews use an atomic RPC.
- Dashboard counts are exact instead of truncated client estimates.
- UI writes report failures instead of silently ignoring them.
- Account deletion cancels an active Stripe subscription and removes Storage objects.
- Checkout prevents duplicate upgrades; billing UI waits for webhook truth.
- `invoice.paid` restores subscription state; payment failure does not revoke access prematurely.
- Welcome email delivery happens after confirmed signup and is tracked once per user.
- Welcome delivery is awaited before an immediate signup redirect, retries on the next authenticated app load, and is recovered by the daily email job if still unsent.
- Production `service_role` table and sequence grants were restored after drift caused Settings, welcome-email, support, audit, billing, and account-management server writes to fail.
- Files upload directly to Supabase with signed TUS, then process server-side.
- Chat/project/deck/source ownership is verified server-side.
- Normal chat streams incrementally and persists complete or partial responses before closing.
- Explicit workspace requests can search materials, create notes, and create flashcard decks; the final response streams.
- Ranked full-text file search is always enabled, with substring and first-chunk fallbacks.
- All product feature flags and their environment variables were removed.
- Desktop/mobile logout is accessible and uses local-session scope.
- CI blocks on typecheck, lint, production dependency audit, and build.
- OpenAI GPT is primary for chat (since 2026-10-21), with Groq fallback; other AI work remains on Groq.
- Selrano learns a style directive from conversation history and uses durable content memories when relevant.
- Established accounts with no memories can bootstrap up to 12 durable facts from as many as 80 earlier user messages. This runs **after** a reply is sent, at most once a day per account (`maybeBootstrapMemories`). It used to run in front of the answer on every message and was a major cause of slow and failing chat.
- Explicit recall prompts such as "what do you remember about me?" return the strongest stored memories without requiring lexical overlap.
- User messages use soft prompt cards; assistant responses use a readable editorial layout with copy, read-aloud, and regenerate actions.
- The waiting state is a compact orbiting ring (`components/thinking-trace.tsx`), shown only until the first words of a reply appear.
- Conversations can be deleted directly from the chat list, including on touch layouts.
- The Study navigation icon now uses a modern brain-circuit mark.
- Public pricing and guide copy no longer advertise exact AI message allowances.
- Opted-in accounts at least seven days old are eligible for a weekly workspace check-in, subject to a seven-day minimum between lifecycle emails.
- Lifecycle sends are claimed in the log before delivery to prevent duplicates. A failed send removes its claim so it can be retried.
- Every chat message is one streaming Groq request that also offers `web_search` and the workspace tools, so the model itself judges when it needs current information. There is no separate tool-decision round trip.
- Malformed Groq tool-call output (a tool call written as text and rejected by Groq as `tool_use_failed`) is parsed from the rejected error and recovered (`recoverMalformedToolCall` in `lib/groq.ts`; it handles the `<function=name {...}>` form and a JSON object with a name and arguments). The llama model that produced it is shut down, so this is now a safety net.
- The Settings billing panel no longer shows the redundant AI today/Projects/Decks usage counters.
- Generic sparkle iconography was replaced with context-specific icons: a crown for Pro/premium actions, the Selrano brand mark for "Made with Selrano" attribution, and the existing wand icon unified across all AI-transform actions (flashcard generation, note transforms, quick actions).
- The landing page uses a scroll-in reveal (`components/reveal.tsx`, framer-motion). The August cursor spotlight was removed in the November 4 redesign.

## Production database

The tracked production migration history observed during the audit was:

1. `20260706160103_pro_waitlist_launch_email`
2. `20260706163345_restore_support_request_insert`
3. `20260710214928_reconcile_launch_contracts`
4. `20260711001827_restore_service_role_table_grants`

The production schema also contains objects from older numbered SQL files that were applied outside migration tracking. The reconciliation migration is intentionally idempotent. Never assume `supabase db push` is safe without comparing remote history and schema.

The July 24 production inspection confirmed that `style_profiles`, `content_memories`, and `lifecycle_email_log` exist in the live database. `20260724000000_selrano_personalization.sql` is not present in the tracked remote migration list, so do not apply it blindly. Compare the live schema first.

Key live contracts verified after reconciliation:

- lifecycle emails default to opt-out
- welcome-email delivery tracking exists
- 7 ownership triggers exist
- 2 plan-limit triggers exist
- `record_study_review` is available to authenticated users
- trigger-only privileged functions are not executable through the public API
- `service_role` has all required public-table and sequence privileges, including default privileges for future objects

AI quota: `reserve_ai_usage` in `20260813120000_founding_pricing_limits.sql` allows Free 20 requests per UTC day and Pro or an active referral bonus 1500 per UTC month, matching `lib/plans.ts`. That migration is not in the July list above, so confirm it is applied in production. When a chat turn produces no answer, `refundAiRequest` (`lib/ai-usage.ts`, service role) deletes the newest `ai_usage_events` row for that user and route so a failure does not cost a message. Edits and regenerations still count.

The July 11 email incident was caused by production migration drift: the server role had schema access but was missing table privileges. The live grant repair fixed the Email preferences error immediately. The signed-in production check confirmed **Send tips & feature reminders** now persists successfully. `RESEND_API_KEY`, `EMAIL_FROM`, and `CRON_SECRET` are present in Vercel production/preview configuration (`SUPPORT_INBOX` is also set but no longer used). The July 10 account affected by the incident was recovered through the deployed welcome-email batch at `2026-07-11 00:31:51 UTC`; the database shows one welcome audit event, confirming one delivery without duplication.

The July 24 lifecycle investigation found that preferences were saving correctly, but active established users could age out of every narrow tip campaign. The live database had no lifecycle-email log rows for the opted-in active account. The new weekly check-in closes that eligibility gap. A real external lifecycle email was not triggered manually during local verification, so confirm the next scheduled production run and its log entry before treating delivery as fully observed.

The July 24 memory investigation found historical user messages but no content-memory rows for the established active account. The application backfills durable memories from earlier conversation history when the memory table is empty (now in the background, see above), then treats direct recall questions as a request for the strongest stored facts.

## AI request lifecycle

1. Authenticate the user (API routes skip the middleware session check, so there is one auth round trip, not two).
2. In parallel: verify thread/project ownership and reserve daily AI usage atomically.
3. In parallel: load recent history, project context, style profile, and relevant durable memories, while saving the user message. History is the last 12 messages within 8,000 characters (each clipped to 2,000); project context is capped at 9,000 characters; answers are capped at 4,096 completion tokens, which include the hidden reasoning (see "Groq models"). These limits keep every request small enough for Groq's per-model token limits.
4. Send one streaming Claude request (Groq if Claude is not configured or cannot begin output) that offers workspace search, live web search, note creation, and flashcard creation. A normal answer streams immediately; a tool call runs the tool and then streams the final answer. Attached files (`fileIds`) are added to the prompt as the user's own material.
5. The reply is a stream of JSON lines (`lib/chat-stream.ts`): `start` (the conversation id, sent at once), `status` (what a tool is doing), `text` (the next words), and `error` (nothing could be produced; the page restores the user's text). Checks that fail before generation starts (sign in, ownership, the daily limit) are still plain JSON errors. The opening words are held for a moment so a "let me look that up" lead-in before a tool call never flashes on screen.
6. Claude falls back to Groq before output, never midway through visible text. Groq limits are per model. If the main model (`GROQ_MODEL`, default `openai/gpt-oss-120b`) is rate limited or gone, `GROQ_FALLBACK_MODEL` (default `openai/gpt-oss-20b`) is tried at once; if both are limited, the shortest requested wait (up to 9 seconds) is honored once.
7. An empty reply is retried once without tools. If nothing can be produced, the just-saved user message (and a thread created by this request) is removed, the reserved usage is refunded, and the page puts the text back in the box.
8. Remove em dashes at every model-output boundary.
9. Persist the assistant response before closing the stream, unless Stop already saved a reply (the newest message in the thread is then an assistant message). Generation runs to completion even if the browser leaves.
10. After the response (`after()`): update the thread timestamp, extract new durable memories (only when the message is personal; background model `GROQ_BACKGROUND_MODEL`), and bootstrap memories from history at most once a day. None of this is ever in front of an answer.
11. The page keeps one reply in flight (Enter is ignored while busy), tidies half-streamed Markdown (`lib/stream-markdown.ts`), and hands the streamed bubble over to the saved row without remounting it. Opening another chat mid-reply stops listening (the server still saves the answer); Stop saves what was shown.

Each finished reply logs one `[chat] reply` line with time to first word, total time, length, tool count, and whether the browser left, which is the quickest way to check speed in the Worker's logs.

## Tests

`npm run test:e2e` builds the app into `.next-e2e`, serves it on port 3000, and starts two offline stand-ins (`e2e/support/mock-servers.mjs`): a fake Supabase on port 54321 and a fake Groq on port 54322. No accounts or network are needed. `E2E_DEV=1` uses the dev server instead of a production build.

- `e2e/public.spec.ts`: public pages and closed sign-ups. The landing page offers the waitlist and no dead-end "Get started" link; joining stores the email in `pro_waitlist` with source `signup_waitlist`, a repeat stays one row, and an invalid email is refused; marketing, sign-up and legal pages open; removed support pages stay gone; robots allow public pages; protected routes redirect to sign in; signed-out Pro checkout goes to sign in.
- `e2e/chat.spec.ts`: streaming without flashes, unfinished Markdown, empty replies, rate limits and model fallback, memory work staying off the critical path, prompt size, tool lead-ins, leaving mid-answer, double Enter, and the daily limit. These only run against the local setup, not a deployed site.
- `e2e/chat-experience.spec.ts`: bursts are revealed smoothly (no frame jumps more than 80 characters), Stop (button and Esc) saves only what was shown, tool status, the sidebar (new chat appears, rename, reopen, delete), attachments reaching the model and showing on the message, code blocks and tables, jump to latest, and the phone menu.
- `e2e/account.spec.ts`: signed-in checks; skipped unless you set `E2E_EMAIL` and `E2E_PASSWORD` for your own test account.

On a Mac, install the browser once with `npx playwright install chromium`, then `npm run test:e2e`. If a machine's preinstalled Chromium does not match this Playwright version, point the tests at it with `PW_CHROMIUM_PATH` (in Claude Code cloud sessions: `PW_CHROMIUM_PATH=/opt/pw-browsers/chromium npm run test:e2e`).

To reproduce a chat bug before changing code, use the rig: the fake Groq can be told to fail, rate limit, return nothing, call a tool, wait before the first word (`firstTokenDelayMs`), send bursts (`chunkChars`), or stream slowly (`POST http://localhost:54322/__control`, see `e2e/support/session.ts`). CI runs the same suite on every push to `main`.

## Validation and release

```bash
npm install
npm run setup:check
npm run typecheck
npm run lint
npm audit --omit=dev --audit-level=high
npm run build
npm run test:e2e
rg -n '\x{2014}' app components lib
git diff --check
```

Push to `main`, watch GitHub Actions, confirm the matching Workers Builds deployment under **Workers & Pages > selrano > Deployments**, and verify the real production flow. A passing Next.js build or the offline tests do not validate Supabase migrations, Storage, Stripe webhooks, real Groq behavior, or Resend delivery.

## Known limitations and next priorities

1. Premium chat rendering, direct list deletion, and explicit memory recall were not independently confirmed on the real account after the July 24 merge. The owner confirmed on 2026-10-13 that chat itself works well.
2. Watch production logs for `[chat] tool-enabled stream failed` entries (a tool-enabled request that failed and was retried without tools) and for `[groq] ... unavailable` lines, which show how often the fallback model is used.
3. Supabase `HEAD .../select=id` count queries (`projects`, `notes`, `files`, `flashcards`) were observed returning 503 in production logs during the 2026-07-25 investigation. Not root-caused. The August 8 migrations (hot-path indexes, scalar-subquery RLS policies) are in the repo, but their application to production has not been verified. The owner chose not to pursue this on 2026-10-08.
4. Confirm the next scheduled lifecycle-email run creates a `weekly_digest_YYYY-MM-DD` log entry and delivers to the opted-in account.
5. Done November 18: GitHub Actions use `actions/checkout@v7`, `actions/setup-node@v7`, and `actions/upload-artifact@v7`, clearing the Node 20 runtime warning.
6. The Supabase performance-advisor warnings (missing foreign-key indexes, RLS policies calling `auth.uid()` without a scalar subquery) are addressed by the August 8 migrations in the repo. Confirm they are applied and re-run the advisor.
7. Supabase leaked-password protection is unavailable on the current plan. Sign-ups are closed and visitors join the waitlist (see "Redesign and waitlist"); when they reopen, email confirmation is disabled, so signup creates an immediate session and the Resend welcome email is the first account email.
8. Monitoring is logs only: `[server-error]`, `[client-error]`, and the `[chat] reply` timing line. There is no alerting, error grouping, or product analytics beyond Vercel Web Analytics. Add them before scaling paid acquisition.
9. Browser tests cover public pages, the waitlist, and chat. Notes, the real upload path (the signed upload goes to Supabase Storage, which the fakes do not imitate), flashcard generation, study, billing, and logout are not covered, and the tests are not in CI.
10. There is no public contact channel (see "Support and contact").
11. Scanned PDFs are unsupported and images are limited to about 2.8 MB.
12. Compare the OpenAI GPT conversational voice on real questions with the owner; automated tests do not judge answer quality.
13. Parked ideas (owner said "not now", 2026-10-13): when web sources disagree because something changed over time, answer with what it was before and what it is now, citing each, and pass source dates to the model (it currently sees none); a small "Searched the web" label on replies that used search; possibly raise the 20-per-day Free cap for the owner's own account.

## Recent release commits

- `9ed46dd` (2026-11-05): remove every pill badge from the site and the app
- `69a60e8` (2026-11-05): hide referrals while sign-ups are closed, end the branch preview
- `6c24d0c`: patch Next.js to 15.5.29 (critical advisory) and document the redesign
- `dee302f`, `dac3552`, `0e7daef`, `44980fd` (2026-11-04): the editorial redesign (fonts and tokens, landing page and waitlist, public pages, app pass)
- (2026-10-14): delete the iPhone app and the API's bearer-token sign-in
- `cce338d`: start the iPhone app (since deleted); table dividers no longer flash while streaming
- `1f4300b`: record the model direction (Haiku next, Gemini ruled out)
- `b964040`: chat answers think harder on Groq (medium reasoning by default)
- `686a433`: smooth streaming (steady reveal instead of bursts)
- `a133058`: chat redesign (one sidebar, Stop, live tool status, attachments, richer answers)
- `ce68b6f`, `9a2cc8c`: Selrano made private to an email allowlist
- `7454166`: correct the support removal date
- `473fa4a`: refresh the handoff for the Groq-only, main-only, support-free state
- `72776ef` — fix slow, failing, and flickering chat; add offline end-to-end tests
- `4d5d7a2` — only deploy `main` on Vercel
- `ad78c9a` — switch Groq defaults to models that still exist
- `63422a9` — make Groq the only AI provider and stream chat without a blocking tool pass
- `a8ec000` — Playwright tests and Tailwind config fix for newer Node
- `a45f713` — server and browser error reporting
- `faeb1c3` — read text in uploaded images (later limited to images, see "Changes since the August 13 baseline")
- `7f8406e` — remove the support page, form, API, help center, and support email
- `3dd94ef` — patch critical and high production dependency advisories
- `cc4140a` — restore the August 13 state (`36354bf`) after the repository reset
- `36354bf` — update founding Pro pricing and plan limits (the baseline)
- `2b1a908` — merge `landing-page-aesthetics`: spotlight/reveal treatment for the landing page and pricing cards
- `e9fd5f5` — remove usage stat cards from Settings and use more specific icons
- `de0b2c2` — recover malformed Groq function calls instead of dropping them
- `79d56c3` — make web search a model-callable tool instead of a keyword gate
- `6c5d771` — merge the adaptive Selrano AI experience into `main`
- `9c9a4b1` — polish chat and repair lifecycle systems
- `6556d2f` — transform Selrano into an adaptive AI workspace
- `97c3ce6` — remove generic marketing icons
- `710f2be` — refine Selrano product positioning
- `33e0c7f` — repair email delivery and production grants
- `028906f` — ship all product capabilities by default
- `6d51a27` — stream AI chat responses by default
- `610a977` — use reliable local sign out
- `f90120b` — make sign out reliably accessible
- `a9a4eb8` — fix signed resumable uploads
- `e8aa14c` — harden launch-critical product flows
