# PicPet Companion

<p align="center">
  <img src="docs/demo.gif" alt="PicPet Companion demo" width="280" />
</p>

A SwiftUI demo addressing the single most actionable App Store review of
[PicPet (a16z Speedrun SR006)](https://apps.apple.com/us/app/picpet/id6742077014) —
**"notifications too emotionally manipulative"** — by replacing the loud
push with ambient Home Screen widgets and a "your friend is about to feed
the pet" Live Activity.

Same urgency. No guilt.

## Why this exists

PicPet has 54% D30 retention (industry-best for a16z SR006 cohort) and 160K DAU,
all on a daily-decay social loop: friends co-raise one pet, if photo submissions
stop, the pet dies, and weekly leaderboards drive competitive feeding.

The retention comes from real social pressure. But the surface for that
pressure today is **push notifications** — and the TW App Store storefront
has the verbatim user complaint *"notifications too emotionally manipulative,
please add customizable modes."*

This is the most beautifully ironic gap in mobile retention design: the thing
that makes PicPet sticky is also what makes power users complain. The fix
isn't softer copy — it's a different surface.

## What's wired

### Quiet Mode swap — [`PicPetCompanion/Push/PetEventEngine.swift`](PicPetCompanion/Push/PetEventEngine.swift)
A persistent toggle that swaps push notifications for ambient surfaces only
(widget + Live Activity). The same event ("Sarah is about to feed Mochi")
reaches the user, but as a Dynamic Island appearance instead of a haptic
alert. UserDefaults-backed; persists across launches.

### Group Feeding Live Activity — [`PicPetCompanionLiveActivity/PicPetWidgetBundle.swift`](PicPetCompanionLiveActivity/PicPetWidgetBundle.swift)
Two phases under one ActivityKit activity per pet:
- **`.nudge`** — fires when a group member opens their camera. Lock Screen
  shows the composer's avatar + "Sarah is about to feed Mochi" with a soft
  countdown. Dynamic Island shows the pet emoji + monospace composing timer.
- **`.critical`** — fires when hunger is critical AND no one is composing.
  Calm "Mochi is hungry — 2h 14m until starves" instead of a panic push.

Phases live in one ContentState because ActivityKit throttles activity
counts and pushes. Modeling both states under one activity per-pet lets
the host app start once and `update`.

### Pet Status WidgetKit widget — [`PicPetCompanionLiveActivity/PicPetWidgetBundle.swift`](PicPetCompanionLiveActivity/PicPetWidgetBundle.swift)
Four sizes: `systemSmall`, `systemMedium`, `accessoryRectangular`,
`accessoryCircular`. Shows hunger %, cleanliness %, last feeder + emoji,
hours until starves. **Background tint shifts from indigo → orange → red**
as hunger crosses thresholds. The widget is the user's first glance of
the day — the cheap retention surface PicPet doesn't currently ship.

### PetEventEngine — [`PicPetCompanion/Push/PetEventEngine.swift`](PicPetCompanion/Push/PetEventEngine.swift)
Single source of truth for pet state, group events, and the Live
Activity lifecycle. The real implementation consumes APNs pushes
triggered by your backend:
- `compose_open` event → start `.nudge` activity
- `compose_close` event → end activity
- `hunger_critical` event → start `.critical` activity
- `fed` event → end activity + update pet

The demo simulates both paths via on-screen buttons so the flow is
fully exercisable on simulator + device without backend changes.

## Map to PicPet's review-driven pain

| Review complaint (verbatim from TW storefront) | This demo's answer |
|---|---|
| "Notifications too emotionally manipulative" | Quiet Mode swaps pushes for widget + Live Activity |
| Stale "join my pet" requests after friend leaves | Group state cleared via engine reconciliation (stub) |
| Forgot the pet exists for a day | Widget surfaces hunger % every glance at the home screen |
| Panic when revival cost lands without warning | Critical Live Activity gives 3-hour heads-up calmly |

## How to plug in real PicPet events

The engine consumes 4 event kinds. Hand me your APNs payload schema and the
swap target is `PetEventEngine.handleRemotePush(_:)` — single function. The
mock event simulators (`simulateGroupMemberComposing`, `simulateCriticalHunger`,
`feedFromActiveNudge`) are wired into the UI for demo purposes only and
would be removed in production.

## Run locally

```sh
xcodegen generate
open PicPetCompanion.xcodeproj
# Cmd+R on iPhone simulator
# Long-press home screen → + → PicPet to drop in the widget
```

Tap any group member chip to simulate them composing → Live Activity fires.
Lock the device to see it on the Lock Screen / Dynamic Island. Toggle
Quiet Mode to see the push-vs-ambient swap.

## Stack

iOS 17 · Swift 5.9 · SwiftUI · ActivityKit · WidgetKit · UserNotifications
· UserDefaults · no third-party deps

## Who built this

Sushanth Tiruvaipati. Solo iOS dev with 15+ App Store apps shipped, including
multiple shipped widget + Live Activity surfaces (Audexa, ScribeAI,
MeetingMind, Lullaby Haven). Comfortable with the social/retention-loop
problem domain — multiple apps in my portfolio use daily-streak mechanics.

If the "notifications too manipulative" review is real and worth solving
without giving up the retention engine, this is the layer I'd ship for real.
