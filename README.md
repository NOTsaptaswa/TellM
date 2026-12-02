<div align="center">

<img src="docs/screenshots/00-splash.png" width="160" alt="M splash screen">

# M: Tomorrow's menu

**An iOS app for [M](https://tellm.co), the home kitchen service, designed around one daily question:**
*"kal khane mein kya banega?"* (what's cooking tomorrow?)

![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000?logo=apple)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)
![No dependencies](https://img.shields.io/badge/dependencies-none-C797EB)

</div>

Every evening M plans tomorrow's breakfast, lunch and dinner around everyone's needs. The person who runs the kitchen reviews it in seconds, answers a family member's request, swaps a dish if she wants, and M briefs the cook and adds what's missing to the morning grocery order.

---

## The flow: Home → Review → Swap → Done

| 1. Home | 2. Review | 3. Swap | 4. Done |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/01-home.png" width="200" alt="Home"> | <img src="docs/screenshots/02-review.png" width="200" alt="Review"> | <img src="docs/screenshots/03-swap.png" width="200" alt="Swap"> | <img src="docs/screenshots/05-done.png" width="200" alt="Done"> |
| One card asks for one decision: *Tomorrow's menu is ready · 1 request from Riya* | Riya's request first, then each meal with how it meets each person's needs | Two alternatives M has already checked against everyone's needs | The same screen becomes a live timeline: locked → Lakshmi briefed → groceries → confirmed |

1. **Home:** the time-aware greeting and today's date; the **Tomorrow's menu** card, which is the way into the flow; what Lakshmi is cooking now; Fridge and Groceries; and This week. Nothing else on Home asks for a decision.
2. **Review** (step 1 of 2, opens full screen from the bottom):
   - **Riya's request** ("Can we have pasta for dinner?"). Riya is a child, so the request comes to Ananya: **Approve** or **Keep M's pick**. Both can be undone, and skipping it is safe.
   - **Each meal** shows its dish, sides, the needs it respects (e.g. *"Soft and low salt for Dadi"*) and who's eating.
   - **Approve weekday menus automatically** hands routine days to M from now on.
3. **Swap** (half-height sheet): M's pick plus two checked alternatives. If a dish needs something new, it says so ("Adds spinach to the morning order").
4. **Done** (step 2 of 2): "Looks good" locks the menu, and M's work plays out live. Lakshmi gets a brief with everyone's needs, and only the groceries the choices need are added.

## After the decision: control over time

| Home, locked | This week | A draft day | Household |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/06-home-locked.png" width="200" alt="Home after locking"> | <img src="docs/screenshots/07-week.png" width="200" alt="Week strip"> | <img src="docs/screenshots/08-day-draft.png" width="200" alt="Draft day"> | <img src="docs/screenshots/09-household.png" width="200" alt="Household"> |
| The card becomes *Tomorrow's menu is locked* with live progress | Each day shows where it is: **Live**, **Locked**, **Auto**, **Draft** | Later days are M's drafts, reviewed the evening before | Everyone's needs, and **What M handles for you** with a switch to take control back |

- **The week strip shows the hand-over.** Today is *Live*. Tomorrow is *Review*, then *Locked*; its box opens the review directly. Later days are *Draft* with a dashed edge. With auto-approve on, upcoming weekdays show *Auto*; weekends stay drafts.
- **Every hand-over can be undone.** Turning off "Approve weekday menus" on the Household page puts weekdays back to *Draft*. Menus already locked stay locked. The "M now approves…" pill on Home goes straight to that switch.

## Everything else: Tell M

| Tell M | Dark mode |
|:---:|:---:|
| <img src="docs/screenshots/10-tell-m.png" width="200" alt="Tell M chat"> | <img src="docs/screenshots/11-home-dark.png" width="200" alt="Home in dark mode"> |
| A chat for anything outside the daily menu, like guests or running out of curd. Replies stream in. The 🎤 lets you talk instead of type; nothing sends until you tap Send. | Every colour has a light and a dark value. |

## Scope

The brief asks for **3–5 screens forming one clear flow**. Home → Review → Swap → Done is that flow. Day, Household and Tell M are small supporting views that give the flow its context.

**Assumptions**
1. **M drafts tomorrow's menu every evening.** It already knows each person's needs, the pantry and Lakshmi's schedule, so the household reviews a plan instead of making one.
2. **Ananya is the only one who approves.** Others, like Riya, can ask for a dish; only Ananya accepts or declines. M, not Ananya, briefs Lakshmi.
3. **The app is opened the evening before.** Only tomorrow needs a decision; later days stay M's drafts. Nothing is saved between launches.

**Left out**
- **Guest and special-day planning:** hosting parents or a festival changes the headcount, the dishes and the timing. That is a separate flow with its own decisions. Here it goes through Tell M, and M folds it into that day's draft.
- **Lakshmi's app:** the cook has her own side (her brief, her hours, her leave), but she isn't the primary user. Ananya only needs to know Lakshmi has been briefed and has confirmed.
- **Grocery browsing and checkout:** M orders from the pantry levels and the menu. The household only needs to see what's arriving and when, not build a cart.
- **Recipes and nutrition tracking:** useful, but they don't help answer "what's for tomorrow?" and would crowd the one decision on screen.
- **Backend, sign-in and saved data:** the brief asks for mock data. Instead, a mock service adds real delays and can fail on demand, so every loading and error state can be shown.

All dates come from today's calendar; nothing is hard-coded.

---

## Run it

Clone the repository, open `TellM.xcodeproj` in Xcode 16 or later, and press **Run** on any iPhone simulator running iOS 17 or later. There are no packages, no setup and no backend; mock data lives in [`TellM/Resources`](TellM/Resources).

**To see the error states:** in Xcode, go to *Product → Scheme → Edit Scheme → Run → Arguments* and add:

```
-failNext loadMenu,lockIn
```

The next call of each listed type fails once, so **Try again** succeeds. Available failure points: `loadToday`, `emptyToday`, `loadMenu`, `lockIn`, `liveUpdates`, `sendMessage`, `midReply`, `saveMember`.

## Constraints

| Requirement | How |
|---|---|
| iOS 17+ | Deployment target 17.0, Swift 6 strict concurrency |
| SwiftUI | Every screen is SwiftUI, using `@Observable`, `NavigationStack`, `#Preview` and async/await |
| Mock data, no backend | `today.json` and `tomorrow.json`, served by `MockKitchenService` |
| No third-party packages | Only Apple frameworks: SwiftUI, Foundation, Observation, Speech, AVFoundation |
| Light and dark mode | Every colour token has light and dark values |
| Dynamic Type | Text styles throughout; rows become columns at accessibility sizes; tested at AX sizes |
| VoiceOver | Labels and hints on every control, grouped cards, decorative images hidden |

## Architecture: MVVM

```
TellM/
├── App/           Entry point, dependency container (AppEnvironment), shared PlanStore
├── Models/        Codable structs: TodaySnapshot, MenuDraft, Confirmation, AppError…
├── Services/      KitchenServicing protocol, MockKitchenService (actor), SpeechTranscriber
├── ViewModels/    @Observable @MainActor: Today, MenuReview, Tracker, TellM, MemberEditor
├── Views/         Splash, Home, Menu (Review + Swap), Plan (Done), Chat, Components
├── DesignSystem/  M colours (light + dark), type, the M logo as a SwiftUI Shape
└── Resources/     today.json, tomorrow.json
```

- **Views** render state and forward what the user does. They hold no business logic.
- **ViewModels** keep each screen's state as explicit enums (`idle / loading / loaded / failed`, `editing / locking / failed / locked`), so impossible states can't happen.
- **The service is a protocol.** The mock is an `actor` that decodes JSON, adds realistic delay, streams chat replies with `AsyncThrowingStream`, and can fail once on demand. A real API client could replace it without touching a screen.
- **`PlanStore`** is the one shared source for locked plans and the auto-approve setting. Home, the week strip, Done and Household always agree.
- **Voice input** uses Apple's Speech framework behind a `SpeechTranscribing` protocol, so it can be swapped or mocked.

## Error handling

Every failure maps to one `AppError` with friendly copy, and every one can be recovered from:

| Where | What the user sees |
|---|---|
| Loading today | Error card with Try again; the rest of Home still works |
| Loading tomorrow's menu | The Home card shows "Couldn't get tomorrow's menu" + Try again |
| Pull to refresh | Banner; the old content stays |
| Empty day | "Nothing planned yet" in the Today card |
| Sending a message | The bubble is marked failed: tap to retry |
| M's reply cut off | Partial reply kept, "Lost you there" + Try again |
| Message M doesn't understand | M asks you to rephrase, with examples |
| Locking the menu | Inline banner, button becomes "Try again", choices are kept; double taps are blocked while saving |
| Voice input | Speech or microphone access denied, or no recogniser: a line above the box says how to fix it, and typing still works |
| Saving a member | The editor stays open with your changes and shows the error; Save tries again |
| Live updates drop | "Live updates paused, your plan's still locked in" + Reconnect, which resumes where it stopped |

**Demo:** launch with `-failNext loadMenu,lockIn` (any of the failure points) to make the next call of that type fail once, so retry works.

## Accessibility

- **Dynamic Type:** every font is a text style. `AdaptiveStack` turns rows into columns at accessibility sizes, and fixed sizes grow with `@ScaledMetric`. Capped at AX3.
- **VoiceOver:** every control has a label and hint, cards read as one sentence, the selected swap option is marked as selected, and M's reply is announced once it's finished.
- **Colour:** light and dark values for every token. Lavender always means *M / your turn*, and green means *done / safe*.
- **Reduce Motion:** the typing dots and the mic pulse stay still.
- **Haptics:** on selection, success and error.
- **Progress:** "Step 1 of 2" and "Step 2 of 2" labels, so you always know where you are.

## Visual design

M's brand on top of the design language of my app [Mise](https://github.com/NOTsaptaswa/Mise): the wave logo, black-and-white ink, and M's lavender as the only accent. Dish names are serif and labels are rounded, which gives a warm, home-kitchen feel. Home has a soft lilac wash that fades into a frosted bar as you scroll, like Apple's Health app.

---

## How I used AI

I used **Claude Code** (Anthropic) as a coding assistant. **The product, the flow, the architecture and the UI are my decisions**; AI helped me write and check the code faster, and I reviewed everything it produced.

**What I decided**
- **The problem and the user:** the daily "what's for tomorrow?" moment, Ananya as the primary user, M as the go-between with Lakshmi and the family, and what to leave out.
- **How the flow works:** Home → Review → Swap → Done; Riya's request as the one decision; auto-approve as a way to hand control to M over time, and the switch to take it back; the status of each day (live, review, locked, draft, auto); Tell M for everything outside the flow.
- **The architecture:** MVVM with `@Observable` ViewModels, a `KitchenServicing` protocol with a mock service over local JSON, a shared `PlanStore`, explicit loading, empty and error states, fail-once error injection for testing, no third-party packages, and dates always worked out from today.
- **The UI:** M's lavender brand and wave logo, a simple Apple-like style, and each visual call along the way (what to remove, the layout of Home, a full-screen review, a mic in Tell M).

**What AI helped with**
- Writing code from my instructions: views, ViewModels and the mock service.
- Filling in the mock JSON. I decided what it holds (the household and everyone's needs, the cook's status, the week's meals, the pantry, the grocery order, tomorrow's draft with Riya's request and the alternatives), and AI wrote it out in that shape.
- Checking the code against the brief's constraints (iOS 17, light and dark mode, Dynamic Type, VoiceOver) and fixing what the checks found.
- Tidying the wording of this README.

**How I reviewed it**
- I read the code it wrote, and I ran the app in the iOS Simulator myself and checked every flow by hand, including the error states (`-failNext loadMenu,lockIn`), in light and dark mode and at large text sizes.
- When something didn't match what I wanted, I had it changed or removed.
- I can explain and change any part of the project.
