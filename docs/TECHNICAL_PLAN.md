# EVERROOM — Technical Plan

## 1. Architecture overview

```
CLIENT                                SERVER
──────────────────────────────        ──────────────────────────────────────────
StarterGui LocalScripts               MainServer.server.lua
  MainHUD / MainMenu /                  ├─ Net.serverSetup()  (creates Remotes)
  RoomCompletion / MemoryCollection /   ├─ require services
  SettingsUI / PauseMenu                ├─ WorldBuilder.build()
StarterPlayerScripts                     │   ├─ BuildingBuilder.build()
  UIController (fade, start state)       │   └─ RoomBuilder.build() → Room modules
  FirstPersonController                  ├─ set registries / visual appliers
  InteractionController                  ├─ PurchaseService.start()
  AudioController                       └─ DataService.start(onPlayerReady)
  MobileController                                 │
ReplicatedStorage/Modules                          ▼
  Config modules + ClientState + UILib   DataService → ProgressionService
        ▲                                         → PurchaseService
        │ Remotes (ReplicatedStorage/Remotes)     → RoomService
        └─────────────── RemoteFunction/Event ────┘
```

## 2. Remotes (`Modules/Net.lua`)

| Name | Type | Direction | Payload |
|---|---|---|---|
| `RequestState` | RemoteFunction | client → server | returns public state snapshot (or nil while loading) |
| `StateChanged` | RemoteEvent | server → client | full public state snapshot |
| `Interact` | RemoteEvent | client → server | `interactId: string` |
| `RoomAction` | RemoteEvent | client → server | `action: string` (currently `"LeaveRoom"`) |
| `RoomFeedback` | RemoteEvent | server → client | `kind, data` (see below) |
| `RestoreRequest` | RemoteFunction | client → server | `upgradeId` → `ok, message` |
| `PurchaseRequest` | RemoteFunction | client → server | `cosmeticId` → `ok, message` |

**RoomFeedback kinds:** `toast {text, icon}`, `dialogue {name, lines, color}`,
`restorations {}`, `openMemories {}`, `restoreSuccess {upgradeId, message}`,
`roomComplete {…}`, `teleport {roomId}` (client fade), `sound {name, volume}`,
`worldReady {building}`.

## 3. State snapshot

Built by `ProgressionService.buildBaseState(player)`, extended by
`RoomService.pushState(player)` with `activeRoom`:

```
starbits, completed{}, memories{}, collectibles{}, stars{}, upgrades{}, cosmetics{},
flags{}, replay{earned, limit, reward}, completedRooms, totalRooms, memoriesCount,
allRoomsComplete, fallbackSession,
activeRoom = { id, name, number, objective, progress, total, hintUsed, finished }
```

Snapshots are deep copies; the client never writes to server data.

## 4. Server services

### DataService
- Owns sessions: `{ player, userId, profile, loaded, canSave, fallback, dirty, … }`.
- `loadProfile`: up to `DataConfig.LoadRetries` `GetAsync` attempts inside `pcall`;
  `nil` → new profile; existing data → `DataConfig.migrate` (versioned, fills
  missing fields, clamps Starbits, always keeps `upgrades.entrance = true`).
- Load failure → **fallback session**: default profile, `canSave = false`,
  never saved (so valid remote data is never overwritten), client gets a toast.
- `saveSession`: deep copies the profile, `UpdateAsync` with retries; marks clean.
- Autosave loop every 120 s, save on `PlayerRemoving`, `BindToClose` save,
  and immediate saves after room completion, hidden keepsake, restoration,
  purchase.
- `onPlayerReady(player, session)` callback into MainServer.

### RewardService
- `awardRoomComplete(player, roomId, { masteryAchieved })`:
  first completion → first reward + Memory + star 1; replay → +10 Starbits
  while `replay.earned < 20` for the current UTC day (resets on day change);
  mastery → star 3. Sets `allRoomsComplete` / `chapter1Complete` flags.
  Saves before returning the result table used by the completion screen.
- `awardHidden(player, roomId)`: once per hidden id → +10 Starbits, star 2,
  `attic_star` also sets `foundAtticStar`.
- Replay rules live only in `RewardConfig`.

### ProgressionService
- `canEnterRoom(player, roomId)` checks `RoomConfig.requiredUpgrade` against
  `profile.upgrades`.
- `restore(player, upgradeId)` validates upgrade, ownership, cost → deducts,
  sets upgrade, saves, calls the registered visual applier, pushes state.
- `buildBaseState(player)`; `applyVisualsFor(player)`.
- No world code inside; `MainServer` injects `BuildingBuilder.applyRestoration`
  and `RoomService.pushState`.

### RoomService
- Rooms register via `registerRoom(roomId, { module, objects, entries, spawn, … })`.
- Per-player session: `roomId, startedAt, progress, total, objective, mistakes,
  hintsUsed, data, finished`.
- `enterRoom`: checks access → teleports character (`PivotTo`) → runs
  `module.start(ctx)` in `pcall` → fade + door sound → push state.
- `leaveRoom`: runs `module.onLeave(ctx)`, teleports to `LobbySpawn`, clears session.
- `ctx` helper table passed to room modules: `entry, part, setDisabled, setPrompt,
  setProgress, setObjectiveText, toast, feedback, sound, mistake, complete, push`.
- `handleInteract`: Exit → leave; Hint → toast hint text, increments `hintsUsed`;
  Hidden → `RewardService.awardHidden` + toast/sound + module `onHidden`;
  everything else → `module.interact(ctx, entry)`.
- `_complete`: guards duplicate completion, evaluates mastery
  (`timeLimit` / `noMistakes` / `noHint`), awards rewards, applies visuals,
  fires `roomComplete` feedback (with finale text if provided) and pushes state.
- `CharacterAdded` re-teleports a player who respawns while in a room.

### InteractionService
- Validates every `Interact`: string id, registry entry, not disabled, rate
  limit (0.15 s minimum gap, max 10 per second), server distance check from
  `HumanoidRootPart` to the closest point of the part's box
  (`range + 7` tolerance).
- Room entries → `RoomService.handleInteract`.
- Building kinds: `Door` (access check, toast "locked"), `Mallow` (state-aware
  dialogue, first-meeting flag), `RestorationStand`, `FutureDoor`, `Bookshelf`
  (slides shelf, sets flag), `Drawing` (text changes when all rooms complete),
  `MemoryHall` (opens Memory UI if restored).
- `RestoreRequest` → `ProgressionService.restore`; `PurchaseRequest` →
  `PurchaseService.requestPurchase`.

### PurchaseService
- Cosmetics only; no gameplay effect. `CosmeticsConfig` IDs default to `0`.
- `requestPurchase` refuses unconfigured IDs ("not available yet"), already
  owned items, and then calls `PromptGamePassPurchase` / `PromptProductPurchase`.
- `ProcessReceipt` (Developer Product): finds the item by product id, requires
  the player to be in-game with loaded data, grants flags idempotently, saves,
  returns `PurchaseGranted` (or `NotProcessedYet` when it cannot be granted).
- `PromptGamePassPurchaseFinished` re-checks `UserOwnsGamePassAsync` on the
  server before granting; returning owners get their flags on join.

## 5. World construction

- `World/PartKit.lua`: part/ball/cyl(standing)/wedge builders, point lights,
  SurfaceGui and BillboardGui text, particles (built-in textures only), and an
  `offsetFactory(origin)` used by rooms.
- `World/Registry.lua`: registers interactables, tags them `Interactable`,
  writes attributes `InteractId, Prompt, Range, Disabled, InteractKind, RoomId`.
- `World/BuildingBuilder.lua`: shell, slabs with stairwell openings, two stair
  flights, lamps, dust, plants, spawn, signs, Mallow (with bob loop), 10 doors,
  future door, Memory Hall (partition, ten displays), bookshelf + hidden nook,
  drawing, Restoration Stand, island + clouds. `applyRestoration(profile)`
  updates every visual group. Returns `{ lobbySpawn, doors, memoryDisplays,
  revealBookshelf, applyRestoration }`.
- `World/RoomBuilder.lua`: `shell()` and shared `addExit`, `addHint`,
  `syncHidden` helpers; builds each room at origin
  `(600 + index*260, 30, 0)`; registers with `RoomService`.
- `World/Rooms/Room01…Room10.lua`: each provides `build(b)`, `start(ctx)`,
  `interact(ctx, entry)`, optional `onHidden`, `onLeave`. Room code never
  touches remote events or profile data directly; it uses only `ctx` helpers
  and its own visuals. Timing/spin loops are Heartbeat tasks owned by the module.

## 6. Client

- `ClientState` (ModuleScript): single owner of the remote connections;
  exposes BindableEvent signals (`StateSignal, FeedbackSignal, ScreenSignal,
  SoundSignal, CursorSignal, PromptSignal, SettingsSignal`) and modal
  tracking (`setModal`, `isModalOpen`), settings values, `playSound`,
  `requestInteract`.
- `FirstPersonController`: Classic camera locked to 0.5 zoom (no zoom-out, no
  shake). While a modal is open → mouse freed (`MouseBehavior.Default`,
  cursor shown) and movement frozen (`WalkSpeed/JumpPower = 0`). Locked play →
  `MouseBehavior.LockCenter`, cursor hidden. Sensitivity = base × setting.
- `InteractionController`: tracks `CollectionService` tag `Interactable`;
  every 0.08 s picks the nearest enabled part within its range, highlights it
  with a `Highlight` and publishes the prompt. `E` or `ClientState.requestInteract()`
  sends `Interact` with a 0.3 s client-side cooldown.
- `MobileController`: on touch devices adds a large round USE button (only (…)
  visible when a prompt exists and no modal is open).
- `AudioController`: one looping music/ambience Sound with fade, SFX from a
  pool of temporary Sounds, volume from settings, preloads configured IDs and
  skips empty placeholders.
- `UIController`: starts `ClientState`, fade overlay for `teleport` feedback.
- `StarterGui` LocalScripts (ResetOnSpawn = false) build their own ScreenGuis
  with `UILib`: MainHUD (pills, objective card with progress bar, pause
  button, prompt, toasts, dialogue box, Restoration Stand, Cosmetics), MainMenu,
  RoomCompletion, MemoryCollection, SettingsUI, PauseMenu (P/Escape).

## 7. Data flow summary

1. Join → DataService loads → `onPlayerReady` → visuals applied, state pushed.
2. Client `RequestState` → snapshot; all UI renders from `StateSignal`.
3. Player interacts → client `Interact` → server validates → room logic runs
   with `ctx` → progress updates push a new snapshot.
4. Completion → RewardService (single source of truth) → save → `roomComplete`
   feedback → completion UI → "Return to the Building" → `RoomAction`.
5. Restore / purchase → RemoteFunction → service validates → save → visuals +
   state push → UI refreshes from state.

## 8. Extension points

- **New room:** add an entry to `RoomConfig`, add a module to
  `ServerScriptService/World/Rooms`, add its name to `RoomBuilder.MODULE_NAMES`,
  add a reward in `RewardConfig` and a door layout row in `BuildingBuilder`.
- **Data changes:** bump `DataConfig.CurrentVersion` and add a migration function
  to `DataConfig.Migrations[oldVersion]`.
- **Paid extras:** paste real IDs in `CosmeticsConfig` only.
- **Audio:** paste asset IDs in `AudioConfig` only.
