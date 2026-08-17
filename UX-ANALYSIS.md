# GymTracker — UX & feature deep dive

> **Status, 11 Aug 2026.** Tier 1 items #1–#5 have shipped, along with backdated
> logging (which wasn't in the original audit). Each is marked **✅ Shipped**
> below with what actually landed. Still open: **#6, the PR redesign** (e1RM,
> rep/volume PRs, persisted PR badges) — PR detection is now kind-aware, but it
> still compares a single best value per exercise. Everything in Tiers 2 and 3
> is untouched.

A read of all 46 Swift files (~4,100 LOC) in `GymTracker/`. The findings below were derived from source rather than from using the app, so the aesthetic section is a read of `Theme.swift` and the view styling rather than a look at pixels.

**What was verified on a simulator after the work landed:** schema migration against a store written by the previous build (all rows preserved; `isFinished`, `isDone`, `kind` defaulted correctly), app launch and Home rendering, unfinished sessions excluded from the streak and heatmap, and set rows correctly starting unchecked with a carried-forward weight. **Not exercised** — tap automation was unavailable, so these rest on the build alone: backdated logging end to end, pruning at finish, export output, inline rename persistence, and duration/bodyweight field entry. The manual checklist is in the plan file.

The app is in good shape: coherent warm-gold editorial theme, a real spacing/radius scale, shared components instead of copy-paste, thoughtful accessibility labels, and genuinely nice touches (the "Last: 8 × 135 lb · tap to use" hint, undo toasts, the PR celebration). The findings below are about what the app *can't* do yet, not about sloppiness.

Effort tags: **[S]** ≈ an afternoon · **[M]** ≈ a weekend · **[L]** ≈ multi-session, schema change involved.

---

## Tier 1 — the six I'd fix first

### 1. A template session has no sense of progress — ✅ Shipped

`startWorkout(from: template)` pre-creates every set up front — `for setIndex in 0..<max(1, defaultSets)` (`LogTabView.swift:193`) — each one `reps: defaultReps, weight: 0`. The session opens fully populated with placeholder rows, and **nothing distinguishes a set you've actually performed from one you haven't.** Mid-workout, on your fourth exercise, there's no way to tell where you are except by reading which weight fields you've filled in — and a set genuinely done at bodyweight (weight 0) is indistinguishable from an untouched placeholder.

This is the app's biggest minute-to-minute UX gap, and it's specific to the template flow — which is the flow the app steers you toward.

**Fix:** add `completedAt: Date?` (or `isDone: Bool`) to `ExerciseSet` and put a checkmark on each row. Tapping it marks the set done and dims the row; the exercise card header shows "3 of 4." Pre-filled template rows start unchecked, so the session reads as a checklist you work down. **[M]**

> **Rest timer — removed.** This finding originally bundled a real bug: `startRest` had exactly one caller, `addSet(to:)`, so the rest timer never fired in the template flow at all (pre-created sets mean you never tap "Add set"). Rather than fix it, the feature was cut — the rest bar, `startRest`/`addRest`/`endRest`/`startRestTicker`, the `restDuration` setting, and its iCloud-synced key are all gone. The set-completion checkmark above stands on its own; it was never really about rest.

### 2. There's no way back into an in-progress session — ✅ Shipped

`startWorkout` inserts *and saves* the `Workout` before navigating (`LogTabView.swift:180-182`), and `cancelSession()` only runs from the explicit Cancel button. Two ways that strands a session:

- **Swipe-back / interactive pop.** `activeWorkout` goes nil, the workout stays saved and empty.
- **App termination** — force-quit, or iOS reclaiming memory while you're in Spotify between sets. `activeWorkout` is `@State`, so a cold relaunch loses the pointer entirely and nothing in the UI leads back to that session. This is the common case in a gym and the one with no recovery path at all.

(Switching tabs is fine — the `NavigationStack` inside the `TabView` retains its state, so you land back in the session.)

The consequences ripple:
- `HomeView.streak` (`:51-64`) counts any workout on a day. An abandoned empty session extends your streak.
- `HeatmapDayCell` paints the square. An abandoned session colors the calendar.
- History shows it as "Empty session" (`WorkoutRowCard.swift:44`) — the only place the app acknowledges the problem, and it's cosmetic.
- And separately: **Home has no "start a workout" CTA at all.** The most-used action in the app requires a tab switch.

**Fix, as one change:** an "in progress" banner pinned at the top of Home ("Push · 3 exercises · 24:15 — Resume"), driven by a `finishedAt: Date?` on `Workout`. Unfinished workouts are excluded from streak, heatmap, and History until finished. That single banner solves the orphan pollution, the missing Home CTA, and the interruption case. Pair it with a "Repeat last workout" button when nothing is in progress. **[M]**

### 3. Bodyweight and time-based exercises are structurally unsupported — ✅ Shipped

Three separate places treat weight > 0 as a precondition for an exercise mattering:

| Code | Behavior for pull-ups |
|---|---|
| `lastTimeByExercise` — `guard ex.sets.contains { $0.weight > 0 }` (`ActiveSessionView.swift:307`) | No "Last: 8 × …" hint, ever |
| `detectPRs` — `guard currentMax > 0` (`:421`) | PR never fires |
| `Workout.totalVolume` = reps × weight (`Workout.swift:39`) | Contributes 0 volume |
| `ProgressTabView` charts max weight | Flat line at zero |

Pull-ups, dips, push-ups, planks, and anything cardio are second-class. This is a data-model gap, not a styling one.

**Fix:** add a `kind` to the exercise (weighted / bodyweight / bodyweight+added / duration) and branch the volume, PR, and hint logic on it. Bodyweight volume = reps × (bodyweight + added). Duration exercises track seconds instead of reps×weight. This depends on body-weight tracking (Tier 2) to be fully correct, but even `reps × 1` as a volume proxy beats zero. **[L]**

### 4. Exercise identity is a bare string with no rename path — ✅ Partly shipped

`Exercise.name` is a free-text field on each workout. Normalization is lowercase + trim (`normalizedKey`, `ProgressTabView.normalize`) — so "Bench Press" and "bench press " merge, but "Benchpress" or "BB Bench" fork forever. And there is **no rename anywhere**: `ActiveSessionView.exerciseBlock` and `WorkoutDetailView.exerciseCard` both render `Text(exercise.name)`, not a `TextField`. A typo permanently splits your history, your PR detection, and your Progress chart, with no recovery path.

**Fix, cheapest version first:** make the name editable in the session and in workout detail **[S]**. The durable version is a first-class `ExerciseDefinition` model that `Exercise` points at, so renaming updates every past instance at once and you get a place to hang muscle group, equipment, and exercise kind **[L]**.

### 5. Data durability is the app's biggest risk — ✅ Shipped

Three facts that are individually defensible and jointly alarming:

1. `makeContainer()`'s first `catch` calls `destroyStore(at:)` (`GymTrackerApp.swift:70-71`) — a *transient* store-open failure silently deletes every workout the user has ever logged. The comment acknowledges this ("it does mean a transient open failure would drop saved data").
2. `iCloudSyncEnabled = false` (`:16`). All the CloudKit-compatible modeling work is done and switched off.
3. There is no export. No CSV, no JSON, no share sheet.

Uninstall, a bad migration, or a transient I/O error and years of training data are gone with no recovery. For a tracker whose entire value is accumulated history, this is the thing I'd fix before any new feature.

**Fix:** (a) Before `destroyStore`, copy the store file aside as `store-corrupt-<date>.sqlite` rather than deleting, and surface a recovery option. **[S]** (b) Add JSON + CSV export via `ShareLink` in Settings, and JSON import. **[M]** (c) Turn on iCloud sync when a paid account is available — the models are already ready. **[S]**

### 6. A PR is max weight only, computed once, and never persisted — ◻️ Still open

`detectPRs` compares current max weight against historical max weight (`:413-439`). That means:
- 3 × 135 and 12 × 135 are the same PR. Rep PRs are invisible.
- Volume PRs are invisible.
- No estimated 1RM, so genuine strength progress at different rep ranges doesn't register.
- The celebration fires once and the achievement vanishes. Nothing in History or workout detail ever shows "you PR'd here."

**Fix:** compute Epley e1RM (`weight × (1 + reps/30)`) alongside max weight; detect PRs on max weight, best e1RM, best reps-at-weight, and session volume. Persist a `PersonalRecord` row so History rows and workout detail can carry a small gold trophy badge — the PR overlay is the best-looking moment in the app and it's currently a one-frame event. **[M]**

---

## Tier 2 — features that would meaningfully expand what the app is for

**Progress tab is one chart of one metric for one exercise, all-time.** It's the thinnest tab relative to its potential.
- Metric switcher: max weight / e1RM / total volume / total reps **[S]**
- Time range: 1M / 3M / 1Y / All — currently no way to zoom in on recent progress **[S]**
- Chart interaction: drag to scrub with a value callout. Right now the points are unreadable — you can see a shape but not a number **[M]**
- Whole-body views: weekly volume, weekly sets per category, sessions per week trend. Everything today is per-exercise; there's no way to answer "am I training enough?" **[M]**
- The exercise picker is a horizontal chip scroll of every distinct name (`ProgressTabView.swift:84`). At 40+ exercises it's unusable — needs search or a searchable menu **[S]**

**An exercise detail screen.** There's no way to see "every time I've done Bench Press" as a list. The Progress chart is the only path to per-exercise history, and it shows one number per session. A dedicated screen (chart + session-by-session set breakdown + PR list) is probably the single most-requested screen in lifting apps. **[M]**

**Body weight tracking.** No weight or measurement log. It's the other half of a training record, and it's a prerequisite for correct bodyweight-exercise volume. **[M]**

**Weekly goal alongside the daily streak.** The flame streak (`HomeView.swift:51`) breaks when you take a rest day — which is exactly what a well-programmed week includes. A "4 of 5 sessions this week" ring would reward the behavior you actually want and stop punishing recovery. Keep the streak; make the weekly target the primary metric. **[S]**

**Faster set entry.** This is where a gym app lives or dies — sweaty hands, 60 seconds of rest, small numeric fields.
- ± stepper buttons on weight (2.5 / 5 lb) and reps flanking the fields **[S]**
- "Copy previous set" / "fill all sets from last time" at the exercise level, not just per-row **[S]**
- Next/Previous field navigation in the keyboard toolbar (currently only "Done") **[S]**

**Session structure controls.**
- Reorder exercises within a session (drag) — order is fixed by insertion today **[S]**
- Superset grouping (A1/A2) **[M]**
- Per-set flags: warmup, drop set, failure, RPE/RIR. Warmups currently count toward volume and PRs, which quietly inflates both **[M]**
- Per-exercise and per-set notes; workout notes are only editable in detail view, not during the session **[S]**

**Logging a workout for a past date. ✅ Shipped** — a "Logging for: Today" selector on the Log tab plus a long-press on any past heatmap day. `finishWorkout()` no longer overwrites a chosen date. Original finding: `startWorkout` always creates `Workout(date: .now)`, `finishWorkout()` overwrites with `.now` again, and History's "Repeat" also sets `.now`. The only retroactive path is: start a session → finish it → open detail → ••• → Edit workout → change the DatePicker. Five steps for "I forgot to log yesterday," which is one of the most common reasons people abandon a tracker. `ActiveSessionView.editHeader` already has the DatePicker — surfacing a "log for another day" entry point on the Log tab is nearly free. **[S]**

**History depth.**
- Month section headers — an unbroken wall of cards after ~30 workouts **[S]**
- A stats header: this month's sessions, volume, most-trained category **[S]**
- Date-range filter; search covers exercises/notes/category but not time **[S]**

**Templates.**
- Duplicate a template; reorder its exercises; sort by last-used instead of `createdAt` **[S]**
- Per-exercise rest duration overrides **[S]**
- Show "last performed" and last session's weights on the template card, so you know what you're walking into **[S]**

**AddExerciseSheet ranking.** Suggestions are alphabetical, capped at 8 (`AddExerciseSheet.swift:13`). Your most-used lift may not appear. Rank by recency then frequency. **[S]**

---

## Tier 3 — platform integrations

Standard iOS surface area, none of it derived from your code, all of it high-perceived-value:

- **Live Activity / Dynamic Island** for the active session — current exercise and set progress at a glance without unlocking. Weaker now that the rest timer is gone (that was its most natural payload), so I'd rank it below the others here. **[M]**
- **HealthKit** — write finished workouts as `HKWorkout` (strength training), read body weight. **[M]**
- **Widgets** — streak + heatmap on the home screen. The heatmap is your signature visual and it's locked inside the app. **[M]**
- **Apple Watch app** — logging from the wrist is the single biggest differentiator in this category. **[L]**
- **App Intents / Siri / Shortcuts** — "Hey Siri, start Push day." **[S–M]**

---

## Aesthetic & UI

The theme is genuinely good — warm off-black `#0E0C0A`, warm white `#F6F1E7`, gold `#E8B04B`, serif display numerals for hero stats, consistent 18pt card radius. It reads intentional, not templated. What I'd change:

**Category color is under-used.** Each category carries a hand-picked color, and it appears in exactly three places: the avatar tint, a 6pt dot, and heatmap squares. Meanwhile `ExerciseChart` is hardcoded to `Theme.accent` regardless of what you're looking at (`ProgressTabView.swift:115`), and `WorkoutDetailView` for a "Legs" session is the same gold as every other screen. Letting category color tint the chart, the detail header wash, and the stat tiles would make the app feel like it knows what you're doing.

**Home's "Recent" section duplicates History exactly.** Same `WorkoutRowCard`, same information. It's five rows of screen real estate that add nothing over the "See all" link. Either make those cards richer (volume, duration, PR badge, "vs last time" delta) or replace the section with something Home-specific: this week's ring, a muscle-group balance bar, or the resume/repeat CTA from Tier 1.

**The heatmap encodes category but not effort.** Every training day is full-saturation regardless of whether you did 3 sets or 30. GitHub's graph works because intensity carries meaning. Modulating opacity by volume (or set count) relative to your rolling average would make the calendar informative at a glance instead of merely present. ~~It also needs a small legend — right now the color language is undocumented in the UI.~~ — the legend is ✅ shipped (scoped to the categories present in the visible range, plus "Multiple" and "Rest"); the intensity ramp is still open.

**Elevation is uniform.** Every `GTCard` carries the same `shadow(radius: 24, y: 8, black 0.4)`, and cards are used for everything — headers, list rows, stat groups, form sections. When everything floats, nothing does. I'd flatten list rows to a surface fill with a hairline border and reserve the shadow for genuinely elevated things (the undo toast, the PR overlay).

**Touch targets in `SetRow` are small.** The delete button is a 20pt glyph (`SetRow.swift:58`), well under the 44pt HIG minimum, and it sits immediately beside the weight field you're tapping mid-set. Numeric fields are fixed at 52/72pt wide (`:111`) — `minimumScaleFactor(0.7)` saves them at large Dynamic Type, but they shrink rather than reflow. A swipe-to-delete on the row, or moving delete into an overflow, would remove the mistap risk entirely.

**Numeral treatment is inconsistent.** `.rounded` in `SetRow` and `StatTile`, `.monospacedDigit()` in detail rows, serif via `Theme.display` for hero stats. Three numeral styles across screens that sit next to each other. The serif hero is a strong choice worth protecting; I'd standardize everything else on monospaced digits so columns of weights line up.

**Dark-mode-only is a defensible choice**, but worth noting it's enforced app-wide via `.preferredColorScheme(.dark)` and every color is a literal in `Theme`. If light mode ever matters, it's a `Color` asset-catalog migration, not a repaint — cheaper to plan for now than to retrofit.

**The PR celebration is the best-designed thing in the app** — the gold circle, the spring scale-in, the tracked caps label. That treatment (glow, serif numerals, letterspaced caps) is the app's design voice at full volume, and it appears once in a blue moon. Borrowing it for streak milestones (10, 50, 100 days) and volume milestones would make the whole app feel like the celebration screen.

---

## Performance — not broken now, will degrade

None of these are user-visible at typical data volumes. I'd expect the first noticeable jank somewhere around 300–500 logged workouts, and it'll show up in the active session first, which is the worst place for it.

- `detectPRs` (`ActiveSessionView.swift:413`) is O(exercises × all workouts × their exercises) on every Finish tap.
- `lastTimeByExercise` (`:296`) walks all history and rebuilds the whole map on every render of the session view.
- `HistoryView.filtered` (`:13`) filters in memory over every workout and every exercise name on every keystroke, rather than pushing a `#Predicate` into the `@Query`.
- `ProgressTabView.points` (`:15`) regroups the entire exercise set from scratch, and `bestEver`, `lastValue`, and `firstValue` each call it again — four full recomputations per render.
The fix for all of them is the same shape: cache the derived maps in `@State`, recompute on data change rather than on render, and move filtering into `FetchDescriptor` predicates.

---

## Small fixes

- ~~Home says "Last 52 weeks" (`HomeView.swift:124`) but `HeatmapView.weeksToShow = 53` (`:13`).~~ ✅ Shipped — the range is now user-selectable (3M / 6M / 1Y) and both the grid and the summary line read the same `HeatmapRange`, so the two can't disagree again.
- `finishWorkout()` overwrites `workout.date = .now` (`:398`), so a session records its *finish* time. Combined with the absence of any duration field on `Workout`, session length is unrecoverable — even retroactively. Worth noting the README already advertises "a running timer shows session elapsed time," which the code doesn't do; adding it properly means a schema change (`startedAt` + `finishedAt`), not a UI tweak.
- Adding the same exercise twice in one session creates two independent blocks, and `lastTimeByExercise` only resolves the first occurrence — the second gets no hint.
- Deleting a category nullifies the link on past workouts, which is safe but lossy: those sessions become generic "Workout 🏋️" forever. A "reassign to…" option in the delete dialog would preserve the history.
- `ContentView` has 5 tabs with Log (a `plus.circle.fill`) in position 2. Once Home has a start/resume CTA, Log arguably doesn't need to be a top-level tab at all.

---

## If I had to pick three

1. **Set-completion checkmarks** (Tier 1 #1) — turns a template session from a wall of placeholder rows into a checklist you work down. The single change that most improves the minute-to-minute feel of using the app in a gym.
2. **Export + stop destroying the store on a transient failure** (Tier 1 #5) — the cheapest insurance against the one failure mode that makes the app worthless.
3. **The in-progress session banner on Home** (Tier 1 #2) — fixes orphaned workouts, streak inflation, heatmap pollution, and the missing Home CTA in one screen's worth of work.
