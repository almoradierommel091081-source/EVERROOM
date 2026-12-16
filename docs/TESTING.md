# EVERROOM — Testing

## What was checked in this environment (no Roblox Studio available)

| Check | Command | Result |
|---|---|---|
| Luau compile of every source file | `lune run tools/check.luau src` | **48 files, 0 failures** |
| Pure game-rule tests | `lune run tools/test_rules.luau` | **48 passed, 0 failed** |
| Rojo project build | `rojo build default.project.json -o everroom-test.rbxl` | **Built successfully** (valid place file, all scripts mapped) |

The rule tests cover: 10 rooms with rewards summing to 555, restoration costs
summing to 555 (0 + 100 + 125 + 150 + 180), replay reward smaller than first
rewards, `SequenceSystem` (progress / wrong reset / complete / matches),
`TimingSystem` (giant 14 s cycle, bubble 7 s window, time helpers),
`SpatialSystem` (train switch validator, mirror rotation + wrap, reset),
`DataConfig` (new profile, migration keeps data, clamps, corrupt input),
`TableUtil.deepCopy`.

### Static review performed by reading the code

- Module require paths and folder layout against `default.project.json`.
- Remote names/argument shapes between client and server (`Net.lua`).
- Interaction ids: unique registry ids, hidden ids match `RoomConfig.hiddenId`.
- Room world offsets: parts positioned through the builder's origin offset;
  absolute `CFrame`/`Position` updates (mirror panes, beam, bubbles, train,
  switch levers) include the room origin.
- `UITextSizeConstraint` and other property ranges clamped.
- Server/client boundary: no reward or completion logic in LocalScripts; the
  client only sends `interactId` / `action` / upgrade or item ids.
- Duplicate rewards: first-completion and hidden awards are guarded by profile
  keys; `RoomService._complete` guards `session.finished`; receipts are idempotent.
- Unlock logic: door access, stair barriers and door lock visuals all use the
  same `requiredUpgrade` / `upgrades` data.
- DataStore error handling: `pcall` around every call, retries, fallback
  session that never saves.

## Not yet checked (must be done in Roblox Studio)

These could not be run here and are **unverified**:

1. Server startup with no errors and world build time on a typical machine.
2. Character spawning at the entrance, first-person camera feel, mouse lock and
   cursor release when menus open; touch controls on a phone.
3. Walking each staircase and reaching every door and the Memory Hall.
4. Each room playable start to finish (see checklist below), including hidden
   keepsake reachability, hint crystal, exit door and completion screen.
5. Visual appearance of every room and restoration step in Studio lighting.
6. DataStore saving in a published place with API access; rejoin restores state.
7. Mobile layout / readability of every panel.
8. Audio playback after real IDs are added.
9. Game Pass / Developer Product prompts after real IDs are added.

## Studio test checklist

### Setup
- [ ] `rojo serve` + Rojo plugin connect (or open the built `.rbxlx`), press Play.
- [ ] Output window: expect `[EVERROOM] Server ready: N interactables...` and no red errors.
- [ ] Main menu appears; Continue closes it and frees the character.

### Core loop (solo)
- [ ] Spawn inside the building; turn around to see the EVERROOM title board.
- [ ] HUD shows Starbits 0, Memories 0/10, room card EVERROOM.
- [ ] Talk to Mallow (intro dialogue, Continue button advances lines).
- [ ] Open the Restoration Stand: Entrance = Restored; others show costs.
- [ ] Locked doors (Rooms 5–10) show a locked toast and rattle sound; Rooms 1–4 open.
- [ ] Enter Room 1, collect 3 stars, completion screen shows +30 Starbits, Welcome
      Memory reveal, star 1 (and star 3 if under 75 s), Return to Building works.
- [ ] HUD Starbits becomes 30; re-enter Room 1: complete again → +10 replay reward,
      no duplicate Memory/first reward.
- [ ] Hidden keepsake (Tiny Comet on the cabinet): +10 once, star 2, permanent.

### Rooms
- [ ] R2 Cloud Kitchen: recipe order works; wrong order resets; take-back works.
- [ ] R3 Upside Garden: watering can required; floating island reachable by jump; flowers bloom.
- [ ] R4 Sleepy Giant: Zzz/awake cycle clear; collecting while awake resets keepsakes only.
- [ ] R5 Bubble Bay: pumps start bubbles; rings glow while bubble is inside; miss is recoverable.
- [ ] R6 Toymaker: wrong gear resets; correct order spins gears and completes.
- [ ] R7 Starry Library: 3 rounds (3/4/5 symbols); wrong input replays the round.
- [ ] R8 Tiny Train Station: wrong routes roll back; A RIGHT, B LEFT, C RIGHT reaches Home Station.
- [ ] R9 Mirror Maze: beam visible and follows mirrors; crystal lights on solution.
- [ ] R10 Moonlight Attic: 3 shards (including rafter shard from crates); 2 dial rounds;
      finale text on completion; attic door lights up; interacts with "Mysterious Door" dialogue;
      Hidden Star high in the corner gives +10.
- [ ] Every room: hint crystal shows the hint; exit door returns to the building lobby.

### Building and progression
- [ ] Restore Staircase (100): barrier gone, stairs climbable to floor 2, lights on.
- [ ] Restore Memory Hall (125): cloth covers gone, collected Memories glow/name, dust cleared.
- [ ] Unlock Second Floor (150): Room 5–7 door strips change to ENTER; doors work.
- [ ] Unlock Third Floor (180): Rooms 8–10 unlock; stair flight 2 barrier removed.
- [ ] Bookshelf (ground floor east): slides aside revealing nook door + note.
- [ ] Old Drawing (ground floor west): normal before 10 rooms; glowing after 10 rooms.
- [ ] Future door (third floor): dialogue only, no gameplay.
- [ ] Memory Hall sign opens the Memories UI once restored.
- [ ] Spend order experiment: buy Staircase first, confirm replays can recover.

### Saving
- [ ] Studio with API access: complete Room 1, stop, Play again → Starbits 30,
      completed/memory/hidden state restored, building visuals restored.
- [ ] With API access disabled: toast says saving unavailable; game still playable;
      nothing overwrites existing data.

### UI / devices
- [ ] Desktop: Main Menu buttons, Memories grid, Settings sliders, Pause (P), Esc behavior.
- [ ] Reduce motion toggle removes pop/scale/fade animations.
- [ ] Sensitivity and volume sliders change behavior immediately.
- [ ] Phone / emulated touch: joystick, swipe look, jump, USE button visibility,
      no overlapping HUD elements, all panels fit the screen.

### Purchases (only after IDs are set)
- [ ] With IDs = 0: Cosmetics panel shows prices and "not available yet" toast; nothing breaks.
- [ ] After configuring a Game Pass: prompt opens; owning it grants cosmetic flags on join.
- [ ] Developer Product bundle: receipt grants all flags once; re-join does not re-grant.

## Known limitations (by design of this environment)

- **Not executed in Roblox Studio.** Runtime behavior is unverified until the
  checklist above is run.
- **Audio is silent until IDs are added** (`AudioConfig` placeholders are empty).
- **Purchases are disabled until IDs are added** (`CosmeticsConfig` IDs are 0).
  Cosmetic flags are stored, but there are no cosmetic world visuals yet.
- **Shared world visuals:** rooms and the building are single shared instances.
  Room visuals, building restoration, the bookshelf position and the drawing
  reflect the most recent player who changed them. This is fine for the
  solo-first target; a multiplayer pass would make them per-player.
- **Settings are session-only** (volumes, sensitivity, reduce motion).
- **Escape key:** Roblox often consumes Escape for its own menu; the P key and
  the HUD pause button always work.
- **Mastery stars** are evaluated per visit (time/mistakes/hints since entering
  the room this visit). They can be earned later on a replay.
- **Replay rewards** use the UTC day for the daily limit (20 replays per day).
- **The drawing changes** when the acting player has all ten rooms complete.
- **Hidden keepsake visibility** is shared: once collected, it stays hidden in
  that session.
- No automated in-engine tests exist (Roblox has no headless test runner in
  this environment); `tools/test_rules.luau` covers the pure logic only.
