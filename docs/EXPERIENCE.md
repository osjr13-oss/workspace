# Selrano | The experience we want to keep

December 11, 2026 · Product and design handoff

**The owner wants a personal AI that helps manage real life.** At 6:12 on a work morning, the owner should already know what changed overnight, when to leave, and which decision needs attention. Asking a good question should be optional.

> The ultimate measure of Selrano’s success should be how much easier your life becomes, even on days you never open it.

That was the principle proposed in our conversation. The owner described the ambition as *kind of like a Jarvis*. The reference is about initiative, continuity, judgment and personality. The product keeps its own identity.

[Try the interactive prototype](experience/Today-demo.html) locally in a browser. It uses fictional details and no accounts. The pictures below show the concept the owner liked, with identifying details changed. They are not screenshots of the current SwiftUI build.

| Wake up | Consider a change | See the revised plan |
| --- | --- | --- |
| ![Morning landscape, briefing and timed agenda](experience/Morning.png) | ![Preview the impact of working late](experience/Change.png) | ![Revised evening and tomorrow](experience/Agenda.png) |

## How we got here

1. **The film made the original promise concrete.** The 25-second launch film opens up a practical question. When should I leave for the airport? Gmail has a 10:30 AM flight, a note says the drive takes 40 minutes, and memory says the traveler likes to arrive two hours early. The answer is 7:50 AM. Three separate pieces of context become one useful decision. The film uses the real mark, warm paper, navy type, source highlights, deliberate motion and an original score. Keep that clarity.
2. **The owner challenged the premise.** Competing head-on with ChatGPT, Gemini, Claude and Grok on the chat box puts Selrano in a race against much larger labs. The opportunity is knowing one person's circumstances well enough to act at the right moment. In the airport example, the next step is to put departure on the day’s plan and tell the person in time, before they remember to ask.
3. **The owner chose a life manager.** A shift, a college deadline, a fitness goal, a bill and time to build a business all compete for the same hours and energy. Bring them together. Give unscheduled activities actual suggested times. Reach out proactively. Keep conversation available for explanations, changes and requests.
4. **The iPhone became the natural home for that experience.** The existing native project was already there. The interactive Today concept got an enthusiastic yes and the owner asked to build it. The website is the desktop companion. Its current home is Chats. Redesigning the website or removing access to chat was never required by this decision.

These are reconstructed decision notes from the discussion, prototype and local implementation. Prototype details illustrate the direction. They are not blanket approval for every control, notification or external action.

## Five qualities to design for

| Quality | What the owner should experience |
| --- | --- |
| Awareness | Selrano connects the overnight request to the shift already on the calendar, the drive home and the daylight left for practice. |
| Memory | It remembers routines, goals, writing preferences and the reasons behind choices. I can see what it used and correct it. A one-off late shift does not rewrite my weekly routine. |
| Initiative | It spots the conflict before I discover it, works out alternatives and brings me a decision while I can still act. |
| Execution | After I choose, the plan changes everywhere it appears. I can see what changed, what stayed fixed and what still needs my approval. |
| Personality | It sounds like one familiar, attentive person across days. It can be warm, brief and specific without reciting my biography or making me feel behind. |

## Walk through the Saturday that sold the idea

The times here describe the interactive story. They are examples, not hard-coded user data or production scheduling rules.

**6:12 AM.** The morning sky is still soft. Beneath the date and first-name greeting, two lines give the shape of the day.

> You’re working until three.  
> I’ve planned a lighter afternoon.

The 6 AM briefing puts two things in view. A manager asked about staying until five. A phone bill is due Monday. The agenda already shows when to leave. The owner can close the phone here and still have learned something useful.

**Open Read briefing.** The demo accounts for 23 overnight emails. It puts two in front of the owner and sets aside 18 promotions and three routine notifications. The important part is the reduction in decisions. Each item has a source and time. In real use, only count messages actually checked, disclose incomplete coverage and avoid repeating acknowledged items unless something changes.

**Tap the manager's request.** The 5:42 AM email asks a question. The confirmed shift still ends at 3 PM. A sheet shows the effect of staying late before asking the owner to choose.

| Moment | Keep the original plan | Plan for a later finish |
| --- | --- | --- |
| 6:30 AM | Leave for work, 25 minutes to drive and five to settle in | Same departure |
| 7 AM | Start work | Same start |
| Afternoon | Finish at 3 PM, lunch and downtime at 3:40 | Finish at 5 PM, dinner and downtime at 5:40 |
| Practice | Throw a football at 4:30 PM while it is light | Move practice to Sunday at 10 AM |
| Personal project | Work on Selrano at 6 PM | Work on Selrano at 7 PM |
| 10:30 PM | Wind down | Preserve wind-down time |

**Plan for a 5 PM finish** and **Keep my 3 PM finish** are both valid choices. The sheet explains that the change affects the sample plan only. It sends no reply. The revised agenda makes the new evening and tomorrow visible together. Go back to Today and the summary should agree with the decision. The owner should never need to reconcile competing versions of the day.

**Try Adjust plan.** The most revealing option is *I’m exhausted. Clear my evening.* Keep fixed commitments, protect rest and show where flexible activities went. In the demo, practice moves to Sunday morning and project work to Sunday afternoon. Restore the regular day in one action. The owner can also revisit the extra shift, overnight updates or upcoming bills. For an individual activity, explain why it was placed there, mark it complete or undo completion, and offer conflict-free alternatives through **Find another time**.

**Follow the bill into Money.** Show the statement source, due date, current balance and projected balance after the bill. In the fictional walkthrough, $640 less $80 leaves $560. A Monday 8 AM reminder can be added or removed. The projected balance is an illustration. There is no payment, live bank connection or real reminder in the demo.

**Open You.** Show the routines and preferences that helped shape the plan. Explain the daylight preference when practice moves. Let the person inspect the assumptions, choose when Selrano reaches out, then return to their day. **Reset prototype** replays the original story.

## The visual direction

- **A sense of place and time.** In the 400 by 840 concept, the sky fills the upper 312 points. The mark and name sit at top left, a quiet bell at right. Date, large serif greeting and two short lines share the sky. A low sun, fine birds and five receding ridges give depth. Leave the text area clear.
- **One continuous screen.** The off-white briefing card crosses the bottom edge of the landscape. It starts around 261 points from the top. The paper below carries the agenda directly. Keep the briefing, next departure and first few commitments visible together at normal text size. Allow scrolling and wrapping at larger text sizes.
- **Time is the organizing structure.** Align times on the left, a thin vertical line and dots in the middle, and activity plus a short reason on the right. Give the next event visual emphasis. Darker markers indicate commitments and softer ones show suggestions. Include the distinction in accessible text and event details.
- **Keep decisions close to the day.** A warm sheet slides over a dimmed but recognizable screen. Show consequences, one specific primary choice and a clear way to keep the existing plan. Returning should preserve context. Use plain labels like Read briefing, Adjust plan and View full agenda.
- **The sky can change while the identity stays steady.** The current Eastern-time illustration uses dawn from 5 to 10 AM, daytime until 5 PM, sunset until 8 PM and stars at night. The original HTML shows sunrise. Local rain, clouds and snow were discussed as a future layer. Weather could also inform outdoor activities. Neither weather nor measured daylight is connected today.
- **Keep the existing design language.** Warm solid paper, navy #1b2d50 for actions, restrained shadows, fine dividers, Newsreader for web titles, Inter for web controls and native equivalents on iPhone. The landscape owns the atmospheric color. Avoid floating status pills, decorative emoji, unnecessary panels and dashboard clutter. See [the design system](../DESIGN_SYSTEM.md) and [visual QA](../design-qa.md).
- **Navigation remains a design decision.** The demo explored Today, Agenda, Money and You. The working app has Today, Chats, Notes, Money and More. Today first is the decision. Preserve access to existing tools while evaluating the rest. The live design should be compared with the three frames above before claiming visual parity.

## How Selrano should reach out

The owner explicitly wanted Selrano to initiate contact. The following levels were proposed in the conversation. The exact thresholds, channels and schedule beyond the local morning option remain open.

| Level | When it earns attention | Example |
| --- | --- | --- |
| Daily briefing | Bundle routine matters into a predictable morning moment. An evening review is optional in the concept. | Your shift starts at seven. Leave at 6:30. Two things changed overnight. |
| Timely reminder | Give enough lead time for an action the owner cares about. | Your phone bill is due today. You asked me to remind you at eight. |
| Important interruption | Something changed and waiting for the next briefing would cost the owner a meaningful choice. | Your manager asked about staying until five. I can move practice to tomorrow and keep tonight free. |

The goal is a short, conversational notification the owner can answer without opening the app. Earn interruptions. Respect work, sleep, notification preferences and lock-screen privacy. Distinguish information from a request for a decision. Group low-priority items. Avoid repeating the same request after it was handled. A quiet day can stay quiet.

## What exists and what is still missing

| Experience | Local implementation on December 11 | Remaining distance |
| --- | --- | --- |
| Start the day | Today opens first on iPhone. A time-based landscape, greeting, briefing and agenda precede money, memory, notes and chat. | Verify the signed-in layout, hierarchy, text scaling and all four sky states on device. |
| Overnight awareness | Opening or refreshing Today fetches up to ten recent eligible Gmail message headers and ranks up to three. | No overnight worker, full inbox review, body understanding or verified extraction of shift requests or bills. Never claim the demo's 23-message review ran. |
| Assign times | Local rules place entered tasks, selected pinned memories and optional mail review around primary calendar events. Missing availability blocks scheduling. | No general reasoning across goals, travel, weather and energy yet. The local 8 AM to 9 PM window cannot generate the demo's early departure or late wind-down. |
| Handle changes | Complete, delay, find earliest time, remove or pause flexible activities. Per-account choices persist for the Eastern day on this device. | A lighter day currently pauses tasks. It does not move them to tomorrow. No automatic shift-impact preview, cross-day plan or synced plan across devices. |
| Proactive contact | Optional 6 AM Eastern local prompt to open Today. Sign-out removes it. | The reminder does not prepare the briefing. Background monitoring, meaningful change alerts, notification replies and evening review are future work. |
| Money and memory | The existing app can show financial summaries and pinned memories. | The demo's linked statement, after-bill forecast, individual reminder and explanation of every placement are illustrative. |

**Trust is part of the experience.** Keep the service private and allowlisted. Keep Today read-only toward Gmail and Calendar. Email content cannot authorize actions. Planning a longer shift, accepting it with a manager and creating a calendar event are separate decisions. Existing Gmail tools may save a requested draft and never send. Money stays read-only. Surface unavailable or stale sources. Do not fill gaps with demo data or infer that free time exists when calendar data is missing.

## Where the next AI should begin

1. Read [the engineering handoff](HANDOFF.md) and inspect the local changes. Preserve the existing work. The simulator installed the app but recorded zero tests. Finish verification before release.
2. Play the demo twice. Keep the original shift once, then choose the later finish and clear the evening. Compare the actual app with both paths. Show the owner the visual difference before making substantial UI changes.
3. Use the Saturday story to evaluate future work. Can the owner tell what changed, why it matters, what happens if they say yes, and what Selrano actually did? Can they decline or undo it? Can they get the benefit without starting a chat?
4. A useful next design discussion is how to prepare a genuinely fresh briefing before the owner opens the app and deliver only changes worth interrupting for. This is a proposed priority. The architecture, permissions, timing, costs and reliability still need decisions.

### Reference material

The portable demo in this folder uses fictional details. The original personalized demo, Today and Shift images, launch film and creative source files are preserved locally in `docs/experience/private/`. They are excluded from Git. Keep them private and out of public assets. The film is a record of the original idea, not a demonstration of the new Today features.
