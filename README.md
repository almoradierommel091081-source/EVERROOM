# EVERROOM

**One door. A thousand little wonders.**

EVERROOM is a cozy first-person exploration and puzzle adventure for Roblox.
You step into an abandoned, dusty building full of strange doors. Behind every
door is a small impossible world with its own challenge, a hidden keepsake and
a collectible **Memory**. Finishing rooms earns **Starbits**; Starbits restore
the building, unlock new floors and fill the Memory Hall.

This repository contains the complete **Chapter One** game source as a
Rojo-compatible Roblox project. All geometry (the building and all ten rooms)
is built from Roblox parts by server code at run time, so no external models
or meshes are required.

---

## What is playable (Chapter One)

- Spawn inside the building, meet **Mallow** the caretaker, explore in first person.
- Ten complete rooms, all free, all solo-playable:

| # | Room | Challenge | Reward | Memory |
|---|------|-----------|-------:|--------|
| 1 | Welcome Room | Collect 3 glowing stars (tutorial) | 30 | Welcome Memory |
| 2 | Cloud Kitchen | Place 3 ingredients in recipe order | 35 | Cloud Cup |
| 3 | Upside Garden | Find the watering can, water 3 flowers | 40 | Floating Flower |
| 4 | Sleepy Giant | Take 3 keepsakes while the giant sleeps | 45 | Sleepy Button |
| 5 | Bubble Bay | Start 3 pumps, catch 3 bubbles in rings | 50 | Bubble Shell |
| 6 | Toymaker's Workshop | Wake 3 gears in the right order | 55 | Golden Gear |
| 7 | Starry Library | Repeat 3 growing glowing-symbol sequences | 60 | Star Book |
| 8 | Tiny Train Station | Set 3 switches, send the train home | 65 | Little Train |
| 9 | Mirror Maze | Turn 3 mirrors to guide a light beam | 75 | Crystal Mirror |
| 10 | Moonlight Attic | Find 3 moon shards, solve the moon dial (finale) | 100 | Moonlight Memory |

- A hidden keepsake in every room (+10 Starbits, permanent once found).
- Three building discoveries: the hidden nook behind the bookshelf, the old
  drawing that changes after all ten rooms are complete, and the Hidden Star
  high in the Moonlight Attic (the same object as Room 10's hidden keepsake).
- Up to three stars per room: complete, hidden keepsake, optional mastery.
- Building restoration: Entrance (free), Staircase (100), Memory Hall (125),
  Second Floor doors (150), Third Floor doors (180) = **555 Starbits**.
- A mysterious locked door on the third floor and a locked door finale in the
  attic that hint at future chapters. They are not playable yet.
- Persistent DataStore saving with versioning, autosave, safe fallback session.
- Cozy UI: main menu, HUD, room completion screen, Memory collection,
  settings, pause menu, Restoration Stand and a cosmetic extras panel.
- Desktop and mobile controls (E to interact, mobile USE button, built-in
  joystick / swipe / jump).
- Cosmetic-only purchase architecture with safe placeholder IDs.

---

## Project layout

```
default.project.json            Rojo project (syncs src/ into Roblox Studio)
rokit.toml                      Toolchain pin (Rojo 7.4.4)
src/
  ReplicatedStorage/Modules/    Shared config + helpers (RoomConfig, RewardConfig,
                                ProgressionConfig, InteractionConfig, DataConfig,
                                UIConfig, AudioConfig, CosmeticsConfig, Net,
                                ClientState, UILib, TableUtil, Systems/)
  ServerScriptService/          MainServer, DataService, RewardService,
                                ProgressionService, RoomService, InteractionService,
                                PurchaseService
    World/                      WorldBuilder, BuildingBuilder, RoomBuilder,
                                PartKit, Registry, Rooms/Room01..Room10
  StarterPlayer/StarterPlayerScripts/
                                FirstPersonController, InteractionController,
                                AudioController, MobileController, UIController
  StarterGui/                   MainHUD, MainMenu, RoomCompletion, MemoryCollection,
                                SettingsUI, PauseMenu (LocalScripts that build their GUI)
docs/                           GDD, ROADMAP, ART_DIRECTION, TECHNICAL_PLAN,
                                TESTING, ASSET_SETUP
tools/                          Lune scripts: syntax check + pure-rule tests
```

## Open and run in Roblox Studio

You need [Rojo](https://rojo.space/) (version 7.x). The pinned toolchain is in
`rokit.toml` (`rokit install` installs Rojo if you use Rokit).

**Option A — live sync (recommended)**

1. Install Rojo 7 (`rokit install` or `cargo install rojo`).
2. In this repository folder run:
   ```
   rojo serve
   ```
3. Open Roblox Studio and create a new **Baseplate** place.
4. In Studio open the Rojo plugin → **Connect**. The plugin uses port 34872
   (`servePort` in `default.project.json`).
5. If Studio's script sync/HTTP settings ask, enable them. Delete the default
   `Baseplate` and `SpawnLocation` if you want, or leave them — the server
   removes them on start and spawns players at the building entrance.
6. Press **Play**. On the first run Studio creates the `Remotes` folder
   automatically (done by the server at run time).

**Option B — build a place file**

```
rojo build default.project.json -o EVERROOM.rbxlx
```
Open `EVERROOM.rbxlx` in Roblox Studio and press **Play**.

**DataStore in Studio:** enable *Game Settings → Security → Enable Studio
Access to API Services* (and publish the place) to test saving. Without it,
each session uses a safe in-memory fallback and shows a small warning; the
game is still fully playable.

**Publishing:** publish the place from Studio, then set
*Game Settings → Security → Enable Third Party Sales / API access* as needed
for DataStore. Game Passes and Developer Products are optional; see
`docs/ASSET_SETUP.md`.

## Controls

| Action | PC | Mobile |
|---|---|---|
| Move | W A S D | Virtual joystick |
| Look | Mouse | Swipe |
| Jump | Space | Jump button |
| Interact | E | Large **USE** button |
| Pause menu | Pause button (top right), `P` (and `Escape` when Studio passes it through) | Pause button |
| Close menus | Click / tap | Tap |

## Developer tools

Optional local checks (need [Lune](https://github.com/lune-org/lune) 0.11+):

```
lune run tools/check.luau src     # compile-check every Luau file
lune run tools/test_rules.luau    # rule tests (rewards, systems, data migration)
```

## Documentation

- [docs/GDD.md](docs/GDD.md) — game design document
- [docs/ROADMAP.md](docs/ROADMAP.md) — phases, milestones and next chapters
- [docs/ART_DIRECTION.md](docs/ART_DIRECTION.md) — visual and audio direction
- [docs/TECHNICAL_PLAN.md](docs/TECHNICAL_PLAN.md) — architecture and data flow
- [docs/TESTING.md](docs/TESTING.md) — test checklist, results and known limits
- [docs/ASSET_SETUP.md](docs/ASSET_SETUP.md) — audio, Game Pass, Developer Product setup

## Honest status

- Built and checked without Roblox Studio: all Luau files compile with the
  Luau compiler (Lune), the rule tests pass, and `rojo build` produces a valid
  place file.
- **Not yet run inside Roblox Studio** in this environment. Gameplay, physics,
  camera feel, UI layout and DataStore behavior must be verified in Studio.
- Audio asset IDs, Game Pass IDs and Developer Product IDs are **placeholders**
  (empty / 0). See `docs/ASSET_SETUP.md`.
