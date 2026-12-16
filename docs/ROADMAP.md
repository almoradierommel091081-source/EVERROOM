# EVERROOM — Roadmap

Status legend: **[x]** implemented in this repository · **[~]** implemented as
architecture/placeholder · **[ ]** planned.

## Phase 1 — Foundation (done in this repository)

- [x] Rojo project (`default.project.json`, `rokit.toml`).
- [x] Shared configuration modules (rooms, rewards, progression, interaction,
      data, UI, audio, cosmetics).
- [x] Server-authoritative data service with DataStore, retries, versioning,
      autosave, leave save, safe fallback session.
- [x] Public state snapshot + remote protocol (`Net.lua`).
- [x] Server-built building and ten room areas from Roblox primitives.
- [x] First-person controller, interaction controller, interaction service with
      rate limiting and distance validation.

## Phase 2 — Chapter One gameplay (done in this repository)

- [x] Welcome Room tutorial.
- [x] Cloud Kitchen, Upside Garden, Sleepy Giant, Bubble Bay.
- [x] Toymaker's Workshop, Starry Library, Tiny Train Station, Mirror Maze.
- [x] Moonlight Attic finale with locked-door reveal.
- [x] Reusable sequence / timing / spatial systems.
- [x] Hidden keepsake per room, room stars, optional mastery.
- [x] Room transitions, exit doors, duplicate-completion protection.

## Phase 3 — Progression and building (done in this repository)

- [x] Starbits, first-completion rewards, replay reward with daily cap.
- [x] Restoration upgrades (Entrance, Staircase, Memory Hall, Floor 2, Floor 3)
      with visual changes (lights, dust, plants, barriers, door locks, Memory
      displays, bookshelf, drawing).
- [x] Memory Hall displays and Memory collection UI.
- [x] Discoveries: bookshelf nook, changing drawing, attic hidden star.
- [x] Mallow with state-aware dialogue.

## Phase 4 — Experience and presentation (done in this repository)

- [x] Main menu, HUD, completion screen, Memory collection, Settings, Pause.
- [x] Mobile USE button and responsive panels.
- [x] Audio controller + placeholder audio catalogue.
- [x] Cosmetic extras panel and safe purchase architecture (placeholder IDs).
- [~] Audio asset IDs, Game Pass IDs, Developer Product IDs.
- [ ] Roblox Studio playtest pass: camera feel, UI layout on devices, physics,
      puzzle tuning, DataStore behavior in a published place.

## Phase 5 — Polish after Studio testing

- [ ] Tune light brightness / atmosphere after seeing rooms in Studio.
- [ ] Add Studio-tested decorative models and spawn orientation checks.
- [ ] Optional: per-player visual state for shared rooms in multiplayer.
- [ ] Optional: persist settings via DataStore.
- [ ] Optional: cosmetic visuals (door themes, Mallow accessories) applied in world.

## Phase 6 — Chapter Two (future content, not playable yet)

- [ ] Decide the two locked doors (third-floor future door, attic door).
- [ ] Add Rooms 11+ with the same room-module contract.
- [ ] Extend `DataConfig.CurrentVersion` and add a migration.
- [ ] New Memory displays / new floor or wing.

## Milestones

| Milestone | Definition | Status |
|---|---|---|
| M0 Source complete | All Chapter One scripts written and compile | [x] |
| M1 Studio smoke test | Play in Studio: spawn, menu, Mallow, Room 1, save/rejoin | [ ] |
| M2 Full playthrough | All 10 rooms, restorations, Memory Hall, attic finale | [ ] |
| M3 Device pass | Desktop + phone layout and controls verified | [ ] |
| M4 Assets | Audio IDs and optional purchase IDs configured | [ ] |
| M5 Publish | Place published, API access on, tested live | [ ] |
