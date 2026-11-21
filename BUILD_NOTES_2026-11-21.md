# Build notes — branch `feature/first-play-polish` (2026-11-21)

Written on Linux, so this was **never compiled**. The first job on the Mac is
`xcodegen generate`, then build, then fix any compile errors (expect a few
small ones). The design is documented in BACKLOG.md §0.5–0.8.

## What changed

| Area | Files | What it does |
|---|---|---|
| Helper hand | `Core/HintSystem.swift`, `Games/GameHost.swift`, all 15 game templates (`.hint(...)` tags) | A silent ghost finger demonstrates the next correct move. Shows ~2s in on a child's FIRST play of each game type, again after ~4s idle; after that only after 8s idle. |
| Who's playing? | `Screens/WhoIsPlayingView.swift`, `App/AppRouter.swift`, `App/RootView.swift`, `Screens/HomeView.swift` | Launch picker when 2+ children exist; player chip (top-left of Home) to switch. |
| Profile fixes | `Core/SettingsStore.swift`, `Screens/ParentAreaView.swift` | Adding a child no longer auto-switches the active child. Age band is per child (old global value = default for existing kids). |
| Motion pass | `Core/Motion.swift`, `Core/Haptics.swift`, Home / StoryHub / WorldMap / Collection / Celebration | `.breathing()`, `.reactsToTouch()`, a star burst at the finger on every correct move (any `Haptics.success()`), a happier sticker reveal. |
| Narration clips | `Core/AudioService.swift`, `tools/narration_clips.py`, `NARRATION_CLIPS.csv`, `Narration/README.md`, `project.yml` | Plays recorded clips when present, falls back to the system voice. Built lines split into pieces via `audio.say([...])`. 492 clips / ~13.6K characters. |

No change to the progress file format. Existing saves load as-is.

## Build

```bash
git fetch && git checkout feature/first-play-polish
xcodegen generate        # REQUIRED: new files + Narration folder
open LittleBibleHelpers.xcodeproj
```

## Likely compile hot spots (check first)

- `HintSystem.swift`: the `guard … else { …; break }` inside the `.drag` case,
  and `.task(id:)` with the `Trigger` struct.
- `CleanUpGame.swift`: `.hint(.destination, when: i == (0..<spots.count).first { … })`.
  If the trailing closure confuses the compiler, pull it into a `let` first.
- `PathwayGame.swift`: `let nextStep = done ? nil : nextStepTowardGoal`.
  Add `: Cell?` if inference complains.
- `AudioService.swift`: `String(format: "%08x", hash)` with a `UInt32`.

## TestFlight test list

**Helper hand (the Sage fix), with Meeting Mode ON:**
- [ ] New child profile → open one game of EACH type. The hand appears within ~2s and shows the right move.
- [ ] Same child, a second game of the same type → no hand unless you wait ~8s.
- [ ] Scarlett's profile → games she's finished show no hand unless she idles 8s.
- [ ] The hand never blocks touches; touching anything makes it vanish.
- [ ] **Every button and drag still responds normally.** A touch-watcher sits over each game, so this is the #1 regression to check.
- [ ] Spot-check accuracy: Match Pairs (taps a real pair), Two by Two, Tap-to-Color arcs (finger lands on the band), Coloring page (lands inside a region), Pathway (first step of a real path).

**Profiles:**
- [ ] With 2+ kids, the app launches to "Who's playing?". Tapping a picture → Home with that child's chip.
- [ ] Parent Area → add a child → the active child does NOT change.
- [ ] Set Sage to Ages 4–5 → switch to Scarlett → her age band is unchanged.

**Motion:**
- [ ] Home animals, world icons and game icons breathe gently (not in sync).
- [ ] Collection: tap a sticker → it hops and wiggles (and says its name with sound on).
- [ ] Correct moves give a small star burst at the finger.
- [ ] Celebration: the sticker hops twice, stars bloom out, and the child's name is in the banner.
- [ ] Nothing feels flashy or loud (CLAUDE.md calm rule).

**Narration (sound ON, Meeting Mode OFF):**
- [ ] With no clips in `Narration/`, everything still speaks in the system voice.
- [ ] Drop in 3–4 test clips (e.g. "Two", "elephants", "Up the ramp they go!") → that line plays recorded; others stay system voice.

## Known gaps / next

- Sticker World (BACKLOG §0.6) is designed but not built.
- Deliver still has its old arrow hint too. Remove it once the hand is proven.
- Rive pilot (§0.7) not started.
