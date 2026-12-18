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

## Architecture: feature-based MVVM

Each feature owns its Models, ViewModels and Views. Shared building blocks live in `Core`, and services sit outside the features behind protocols.

```
TellM/
├── App/                     TellMApp + LaunchView (splash hand-off), AppEnvironment (dependency container)
├── Core/
│   ├── Components/          Buttons, cards, pills, ErrorBanner, TypingIndicator
│   ├── Models/              Shared models: TodaySnapshot (household, meals, pantry…), AppError
│   └── Theme/               M colours (light + dark), type, the M logo as a SwiftUI Shape
├── Features/
│   ├── Splash/              Views
│   ├── Home/                ViewModels (TodayViewModel) · Views (Home, cards, Day)
│   ├── MenuReview/          Models (MenuDraft) · ViewModels · Views (Review + Swap)
│   ├── Plan/                Models (Confirmation) · Stores (PlanStore) · ViewModels (Tracker) · Views (Done)
│   ├── Household/           ViewModels (MemberEditor) · Views (Household, member editor)
│   └── TellM/               Models (ChatMessage) · ViewModels · Views (chat + voice)
├── Services/
│   ├── Kitchen/             KitchenServicing protocol, MockKitchenService (actor)
│   └── Speech/              SpeechTranscribing protocol, SpeechTranscriber (actor)
└── Resources/               today.json, tomorrow.json
```

- **Features** keep everything for one part of the app together, so a feature can be changed or removed without touching the others.
- **Views** render state and forward what the user does. They hold no business logic.
- **ViewModels** keep each screen's state as explicit enums (`idle / loading / loaded / failed`, `editing / locking / failed / locked`), so impossible states can't happen.
- **The service is a protocol.** The mock is an `actor` that decodes JSON, adds realistic delay, streams chat replies with `AsyncThrowingStream`, and can fail once on demand. A real API client could replace it without touching a screen.
- **`PlanStore`** is the one shared source for locked plans and the auto-approve setting. Home, the week strip, Done and Household always agree.
- **Voice input** uses Apple's Speech framework behind a `SpeechTranscribing` protocol, so it can be swapped or mocked.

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

**How I reviewed it**
- I read the code it wrote, and I ran the app in the iOS Simulator myself and checked every flow by hand, including the error states (`-failNext loadMenu,lockIn`), in light and dark mode and at large text sizes.
- When something didn't match what I wanted, I had it changed or removed.
- I can explain and change any part of the project.
