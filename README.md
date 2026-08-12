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

- **Home** — GitHub-style 52-week activity heatmap (anchored to the right edge, scroll left for history). Each day square is color-coded by the category of that day's workout. Days with multiple workouts blend the category colors (sRGB average). Tap any day to see what you did. Also shows a flame-streak counter and the 5 most recent workouts.
- **Log** — Tap a category tile for a blank session, or tap a **template** card to start a session pre-filled with that routine's exercises and target sets. Add exercises by name (autocompleted from prior workouts) and log sets with reps × weight. Each set shows a **"Last: 8 × 135 lb" hint** under the input — the same set from the last time you did this exercise. Sets carry forward the previous set's reps/weight as a default. Finish to save.
- **Templates** — Reusable session blueprints (managed in Settings → Templates). Pick a category, list exercises with default sets × reps. Apply from the Log tab; tweak weights as you go. You can also save any past workout as a template from the History detail screen (••• menu → "Save as template").
- **History** — Reverse-chronological list with horizontal category filter chips and a search bar (exercise names + notes). Trailing-swipe to delete. **Leading-swipe** to "Repeat" — duplicates the workout to today with the same structure + weights, ready to edit. Tap to open the full breakdown (sets, max weight, total volume, editable notes).
- **Progress** — Pick any exercise you've logged. See a Swift Charts line graph of max weight per session, plus best ever, total sessions, and net delta from your first session.
- **Settings → Categories** — Create / edit / delete custom categories. Each has a name, emoji, and color from a curated 12-swatch palette. Deleting a category nullifies its link on past workouts — the workouts stay in History.
- **Settings → Templates** — Create / edit / delete reusable workout templates.

## Design

- Dark mode only (`.preferredColorScheme(.dark)`).
- Deep `#0A0A0A` background, `#1C1C1E` card surfaces with 1pt hairline borders and soft shadows.
- Rounded SF Pro typography, `.rounded` design for numerics, SF Mono for heatmap month labels.
- Native haptics on key actions (workout save, set add, category delete, chip selection).
- Smooth `.spring(response: 0.3–0.35)` animations throughout.
- Swipe-to-delete on History rows and category list rows.

## Tech

- **SwiftUI** for the entire UI.
- **SwiftData** (`@Model`, `@Query`, `@Bindable`) for on-device persistence. Models: `WorkoutCategory`, `Workout`, `Exercise`, `ExerciseSet`, `WorkoutTemplate`, `TemplateExercise`.
- **Swift Charts** for the Progress line graph.
- **Custom SwiftUI** heatmap — no third-party libraries.
- Weight unit: pounds (lb), hardcoded.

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

## Notes

- The app is fully offline. Data lives in the SwiftData store inside the app's sandbox; uninstalling the app deletes everything.
- The starter categories on first launch are a one-shot seed — they won't reappear if you delete them.
- Tested target: iPhone, portrait. iPad will work but isn't visually tuned.
