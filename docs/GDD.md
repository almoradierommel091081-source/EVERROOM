# EVERROOM — Game Design Document (Chapter One)

## 1. Identity

| Field | Value |
|---|---|
| Title | EVERROOM |
| Tagline | One door. A thousand little wonders. |
| Genre | Cozy exploration, puzzle adventure, casual progression |
| Platform | Roblox (Luau), first person |
| Play mode | Solo-first; works with one player online |
| Session | 10–20 minutes for the main path; longer for mastery and hidden keepsakes |
| Business model | Free to play; optional cosmetic extras only |

**Core promise:** every door leads to a different little world; every completed
room gives something meaningful; every discovery restores the building.

## 2. Premise

The player finds an abandoned, dusty building full of strange doors. Behind each
door is an impossible little room. Finishing a room's challenge yields Starbits
and, the first time, a **Memory**. Memories fill the Memory Hall; Starbits
restore the building and unlock floors.

**Mallow**, a small round pastel caretaker creature with a soft golden core,
welcomes the player and gives gentle, state-aware guidance. Mallow is a guide,
not a collectible pet.

The first chapter ends in the **Moonlight Attic**: solving the moon dial wakes a
mysterious locked door (hint at future chapters). A second "future door" sits on
the third floor of the building.

## 3. Core loop

1. Join → the building loads behind the main menu (Continue / Memories / Settings / Credits).
2. Enter the building, talk to Mallow, explore.
3. Pick an open door. Locked doors explain which restoration unlocks them.
4. Inside a room: read the sign, find the objective, solve the challenge.
5. Optional: find the hidden keepsake; ask the hint crystal; earn the mastery star.
6. Completion screen: Starbits, Memory reveal, star rating → return to the building.
7. Spend Starbits at the Restoration Stand; stairs, floors, Memory Hall and lights come alive.
8. Return to rooms for missing keepsakes, stars and replay bonuses (daily cap).

## 4. The building

Three floors (ground y = 0, second floor y = 14, third floor y = 28) plus a roof.
Everything is built from Roblox parts by `BuildingBuilder`.

- **Ground floor:** entrance and welcome area (spawn, rug, sign post, title board),
  Mallow, doors for Rooms 1–4, the Restoration Stand, the bookshelf secret nook,
  the mysterious drawing, and the staircase.
- **Second floor:** doors for Rooms 5–7, the Memory Hall (ten displays), corridors.
- **Third floor:** doors for Rooms 8–10 (Room 10 is the Moonlight Attic door),
  and the mysterious locked future door.
- **Memory Hall:** ten pedestals in two rows. Each display is covered by a dusty
  cloth until the Memory Hall is restored. Collected Memories become glowing orbs
  in their own color with their name floating above; missing ones show `? ? ?`.
- **Staircase:** two flights of 20 steps with real collision. Flight 1 (ground →
  second floor) is opened by the Staircase restoration. Flight 2 (second → third
  floor) is opened by the Third Floor unlock.

### Restoration upgrades

| Upgrade | Cost | Visual changes |
|---|---:|---|
| Entrance | 0 (always owned) | Entrance lamps on, lobby dust cleared, plants appear, door lock strips update |
| Restore Staircase | 100 | Stair barrier removed, stair lamps on, stair dust cleared, plants |
| Restore Memory Hall | 125 | Hall lamps on, cloth covers removed, collected orbs glow, dust cleared, golden plants |
| Unlock Second Floor | 150 | Rooms 5–7 doors change from LOCKED to ENTER, corridor lamps on, dust cleared, plants |
| Unlock Third Floor | 180 | Rooms 8–10 doors unlock, stair flight 2 barrier removed, third-floor lamps on, dust cleared, plants |

Total planned cost: 555 Starbits (equals the sum of first-completion rewards).

**Anti-softlock note:** upgrades can be bought in any order, so a player could
spend 100 on the Staircase before unlocking Floor 2. In that case the daily
replay bonus (10 Starbits, up to 20 replays per day = 200/day) and the hidden
keepsakes (10 each) always allow recovery. No permanent state is lost.

### Discoveries (optional)

1. **Bookshelf (ground floor, east wall):** inspect to slide it aside and reveal
   a tiny hidden door and a note. Sets flag `discoveryBookshelf`.
2. **Old Drawing (ground floor, west wall):** shows a faded house; after all ten
   rooms are complete it changes into a glowing drawing with ten shining windows.
3. **Hidden Star (Moonlight Attic):** Room 10's hidden keepsake, tucked high in a
   dark corner. Sets flag `foundAtticStar` and `attic_star` collectible.

## 5. The ten rooms

Every room: unique palette and geometry, entrance spawn, exit door
("BACK TO THE BUILDING"), hint crystal, objective sign, hidden keepsake, and a
server-side challenge. All use the shared `start / interact / onLeave` contract.

### Room 1 — Welcome Room (tutorial)
- **Objective:** collect 3 glowing stars (center, on a toadstool, behind the big cushion).
- **Teaches:** movement, look, jump, interact. A controls sign sits near the spawn.
- **Hint:** "Look high and low. One star hides behind the big cushion."
- **Hidden:** Tiny Comet (on the corner cabinet).
- **Mastery:** finish within 75 seconds.

### Room 2 — Cloud Kitchen
- **Objective:** select 3 ingredients (Moonmilk, Flour, Berry) and place them in
  bowls 1, 2, 3 in recipe order. Recipe board + three colored swatches show the order.
- **Feedback:** a "SELECTED" tag floats above the chosen ingredient; placed
  ingredients appear colored in the bowl. A wrong placement gently resets the
  active puzzle (no progress lost).
- **System:** `SequenceSystem`.
- **Hidden:** Sugar Spoon (behind the fridge). **Mastery:** no wrong ingredient.

### Room 3 — Upside Garden
- **Objective:** pick up the watering can, then water 3 flowers (third on a floating
  island reached by a step stone). Flowers bud into glowing petals.
- **Hidden:** Star Seed (in the corner bush). **Mastery:** finish within 90 seconds.

### Room 4 — Sleepy Giant
- **Objective:** take 3 keepsakes only while the giant sleeps.
- **Timing pattern:** 14 s cycle, 9 s asleep (`Zzz...` sign, closed eyes, blue snore
  glow) then 5 s awake (`! wide awake !`, open eyes, sound cue).
- **Mistake:** getting caught tumbles the keepsakes back and restarts the cycle;
  nothing permanent is lost. Mastery star is lost for that visit.
- **System:** `TimingSystem`. **Hidden:** Pillow Feather. **Mastery:** never wake the giant.

### Room 5 — Bubble Bay
- **Objective:** start 3 bubble pumps, then touch each ring while its bubble passes
  through it. The ring turns bright gold while a bubble is inside.
- **Timing pattern:** 7 s cycle per pump; the bubble rises for the full cycle and is
  inside the ring roughly 3 s. A miss is recoverable (bubble keeps cycling).
- **System:** `TimingSystem`. **Hidden:** Moon Pearl. **Mastery:** no missed rings.

### Room 6 — Toymaker's Workshop
- **Objective:** turn the Red, Blue, Yellow gears in that order (blueprint + swatches).
  Correct gears light up and spin; a wrong gear jams and resets the sequence.
- **System:** `SequenceSystem`. **Hidden:** Wind-up Key. **Mastery:** no mistakes.

### Room 7 — Starry Library
- **Objective:** watch 3 glowing symbol books flash, then touch them in the same order.
  Three rounds with sequences of 3, 4 and 5 symbols. A wrong touch replays the
  current round only.
- **System:** `SequenceSystem`. **Hidden:** Star Bookmark. **Mastery:** no mistakes.

### Room 8 — Tiny Train Station
- **Objective:** set switches A, B, C (route map: A RIGHT, B LEFT, C RIGHT) and start
  the train. The train follows the real track layout; wrong routes end at a buffer
  and roll back. Switch levers, sign text and branch arrows show the current route.
- **System:** `SpatialSystem`. **Hidden:** Golden Ticket. **Mastery:** first try.

### Room 9 — Mirror Maze
- **Objective:** turn 3 mirrors (90° each) to guide a visible light beam (east → south
  → east → north) into the crystal exit. The beam and crystal update on every turn.
- **System:** `SpatialSystem`. **Hidden:** Prism Shard. **Mastery:** within 100 seconds.

### Room 10 — Moonlight Attic (finale)
- **Stage 1:** find 3 moon shards (behind a trunk, under a sheet-covered table, high on
  a rafter shelf reachable from crates).
- **Stage 2:** repeat two moon-dial patterns (length 3, then 4).
- **Finale:** the locked attic door lights up and the completion screen shows the
  Chapter One outro text. The door stays locked (future content).
- **System:** `SequenceSystem`. **Hidden:** Hidden Star. **Mastery:** no mistakes on the dial.

## 6. Reusable systems

| System | Module | Used by |
|---|---|---|
| Interaction | `InteractionService` + `InteractionController` | everything interactive |
| Collection | room modules + `RewardService.awardHidden` | stars, shards, keepsakes, hides |
| Sequence | `Systems/SequenceSystem` | Rooms 2, 6, 7, 10 |
| Timing | `Systems/TimingSystem` | Rooms 4, 5 |
| Spatial | `Systems/SpatialSystem` | Rooms 8, 9 |

Interaction design: interactables are tagged `Interactable` with attributes
`InteractId`, `Prompt`, `Range`, `Disabled`. The client finds the nearest one,
highlights it and shows the prompt; the server re-checks id, enabled state,
rate limit and distance before running any logic.

## 7. Currency, stars and saving

- **Starbits:** first completion (30/35/40/45/50/55/60/65/75/100 = 555 total),
  hidden keepsake +10 (once each), replay +10 (max 20 replays per UTC day).
- **Stars:** 1 = complete; 2 = hidden keepsake; 3 = mastery (optional).
- **Memories:** one per room, granted once on first completion.
- **Saved profile (version 1, DataStore `EVERROOM_PlayerData`):** `starbits`,
  `completed` counts, `memories`, `collectibles`, `stars`, `upgrades`,
  `cosmetics`, `flags`, `replay` (day, earned, per-room counts), `stats`.
- All rewards are computed and saved on the server. Clients only receive a
  read-only snapshot.

## 8. Controls and accessibility

- First-person camera locked at 0.5 studs zoom; no camera shake.
- PC: WASD, mouse look, Space jump, E interact, Pause button / P (Escape may be
  captured by the Roblox menu).
- Mobile: Roblox joystick, swipe look, jump button, large USE button that only
  shows when something is interactive.
- Settings: music volume, SFX volume, camera sensitivity, Reduce motion.
- Every puzzle gives visual feedback in addition to sound; failure is always
  recoverable; optional hint crystal in each room; generous interact ranges.

## 9. Out of scope for Chapter One

Further chapters behind the locked doors, Mallow cosmetics visuals, avatar
cosmetics rendering, trading, leaderboards, seasons.
