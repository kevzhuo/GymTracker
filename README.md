# GymTracker

A polished, dark-mode-only iOS workout tracker built with SwiftUI + SwiftData. Fully on-device — no login, no backend, no third-party dependencies.

## Requirements

- **Xcode 15+**
- **iOS 17.0+** simulator or device (SwiftData requires iOS 17)
- Swift 5.9 / Swift 5 language mode

## Getting started

1. Open `GymTracker.xcodeproj` in Xcode.
2. Select an iOS 17+ simulator (e.g. iPhone 15 Pro) in the toolbar.
3. Press ⌘R to build and run.

On first launch, three starter categories are seeded (Push 💪 / Pull 🏋️ / Legs 🦵). Delete them in **Settings → Categories** and create your own.

### Running on a physical device

1. Open the project in Xcode.
2. Select the **GymTracker** target → **Signing & Capabilities**.
3. Set your **Team** and change the **Bundle Identifier** to something unique (e.g. `com.yourname.GymTracker`).
4. Connect your iPhone, select it as the run destination, and press ⌘R.

## Features

- **Home** — GitHub-style activity heatmap over a **selectable range — 3 months, 6 months or a year** (your choice is remembered). Each day square is color-coded by the category of that day's workout; days with multiple workouts blend the category colors (sRGB average). A **legend** names the categories actually present in the visible range, and a summary line underneath reports sessions, share of days trained and best streak **for that range**. Tap a day to see what you did, **long-press a past day to log a workout you forgot**. Start a workout directly from Home, repeat your last one, or resume or discard an unfinished session. The seven-day summary counts each completed session, including multiple on one day. Also shows a flame-streak counter and the 5 most recent workouts.
- **Log** — Tap a category tile for a blank session, or a **template** card to start pre-filled with that routine's exercises and target sets. The **"Logging for: Today"** selector backdates the session to any past day. Add exercises by name (autocompleted from prior workouts) and log sets. Each set has a **checkbox** — tick it as you go, or just type a number and it ticks itself; anything left unchecked is dropped when you finish, so pre-filled template rows you skipped don't become phantom sets. Each set shows a **"Last: 8 × 135 lb" hint** from the last time you did that exercise. Tap a previous set to copy it. The session header tracks completed sets and their volume. Finish checks for an empty workout, missing reps or missing hold times before saving. Exercise names are editable inline.
- **Exercise kinds** — Each exercise is *weighted* (reps × load), *bodyweight* (reps, with optional added or assisted load), or *time* (a hold in minutes/seconds). Last-time hints, personal records, volume and the Progress chart all measure the right thing per kind, so pull-ups and planks are first-class rather than silently scoring zero.
- **Templates** — Reusable session blueprints (managed in Settings → Templates). Pick a category, list exercises with default sets × reps. Apply from the Log tab; tweak weights as you go. You can also save any past workout as a template from the History detail screen (••• menu → "Save as template").
- **History** — Reverse-chronological list with horizontal category filter chips and a search bar (exercise names + notes). Trailing-swipe to delete. **Leading-swipe** to "Repeat" — starts an unfinished session for today with the same exercises, reps, weights and times. Check off the sets you perform, just like Repeat on Home. Tap to open the full breakdown (sets, max weight, total volume, editable notes).
- **Progress** — Pick any exercise you've logged. See a Swift Charts line graph of its best value per day — max weight, max reps, or longest hold depending on the kind — plus best ever, distinct session count, and change from the first day.
- **Settings → Categories** — Create / edit / delete custom categories. Each has a name, emoji, and color from a curated 12-swatch palette. Deleting a category nullifies its link on past workouts — the workouts stay in History.
- **Settings → Templates** — Create / edit / delete reusable workout templates.
- **Settings → Data** — **Export** your whole history as JSON (round-trips every field) or CSV (one row per set). The store lives only in the app sandbox, so this is the only backup that survives uninstalling.
- **Settings → Preferences** — Units (lb / kg), body weight (counts bodyweight exercises toward volume), haptics.

## Design

- Dark mode only (`.preferredColorScheme(.dark)`).
- Warm off-black `#0E0C0A` background, `#1B1815` card surfaces with hairline borders and soft shadows, gold `#E8B04B` accent.
- Rounded SF Pro typography, `.rounded` design for numerics, SF Mono for heatmap month labels.
- Native haptics on key actions (workout save, set add, category delete, chip selection).
- Smooth `.spring(response: 0.3–0.35)` animations throughout.
- Swipe-to-delete on History rows and category list rows.

## Tech

- **SwiftUI** for the entire UI.
- **SwiftData** (`@Model`, `@Query`, `@Bindable`) for on-device persistence. Models: `WorkoutCategory`, `Workout`, `Exercise`, `ExerciseSet`, `WorkoutTemplate`, `TemplateExercise`.
- Unfinished sessions carry `isFinished = false` and are filtered out of History, the streak, the heatmap and Progress until saved — an interrupted workout is recoverable from Home instead of polluting your data.
- If the store can't be opened, it is **moved aside** as `store-corrupt-<date>.sqlite` rather than deleted, and offered for export in Settings.
- **Swift Charts** for the Progress line graph.
- **Custom SwiftUI** heatmap — no third-party libraries.
- Weights are stored canonically in pounds and converted at the UI boundary, so switching units never mutates logged data.

## Project layout

```
GymTracker/
├── GymTrackerApp.swift          # @main, ModelContainer wiring
├── ContentView.swift            # Root TabView + tab/nav bar styling
├── Models/                      # SwiftData @Model classes
├── Persistence/                 # First-launch seed
├── Theme/                       # Colors, gradients, hex helpers
├── Components/                  # Reusable UI primitives
├── Features/
│   ├── Home/                    # Heatmap + dashboard
│   ├── Log/                     # Active session flow
│   ├── History/                 # List + detail
│   ├── Progress/                # Swift Charts graph
│   └── Settings/                # Categories CRUD
└── Utilities/                   # Date helpers, haptics
```

## Regression checks

On a Mac with macOS 14+ and Xcode 15+, run `Tests/check.sh` from the repository root. It runs the workout checks against an in-memory SwiftData store and builds the iOS Simulator target without signing.

## Notes

- The app is fully offline. Data lives in the SwiftData store inside the app's sandbox; uninstalling the app deletes everything.
- The starter categories on first launch are a one-shot seed — they won't reappear if you delete them.
- Tested target: iPhone, portrait. iPad will work but isn't visually tuned.
