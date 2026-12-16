# EVERROOM — Asset, Audio and Purchase Setup

EVERROOM needs **no external models or meshes**. The building, rooms, props,
Mallow, UI and effects are built from Roblox parts and code.

Two things use placeholders on purpose:

1. **Audio asset IDs** — every entry in `AudioConfig` has `assetId = ""`.
2. **Paid extra IDs** — every item in `CosmeticsConfig` has `robuxId = 0`.

Until these are filled in, the game runs normally: audio entries are skipped
and purchase buttons politely report that the extra is not available yet.

---

## 1. Audio

File: `src/ReplicatedStorage/Modules/AudioConfig.lua`

Each entry looks like:

```lua
interact = { assetId = "", volume = 0.6, looped = false, kind = "SFX", description = "Generic object interaction." },
```

### How to add a sound

1. In Roblox Studio open **Toolbox → Audio** (or the Creator Store) and pick a
   sound you have the right to use, or upload your own in Creator Dashboard →
   Creations → Audio.
2. Copy the asset ID (the number in `https://create.roblox.com/store/asset/ID`).
3. Replace the empty string with `"rbxassetid://<ID>"`.
4. Sync with Rojo and test in Studio. (Uploaded audio must be owned by the
   experience owner or be public/marketplace audio Roblox allows.)

### Recommended sounds

| Key | Kind | Suggested sound |
|---|---|---|
| `music_building` | music, loop | Soft music box / cozy lo-fi loop, 60–120 s |
| `ambience_welcome_room` | music, loop | Twinkling chimes pad |
| `ambience_cloud_kitchen` | music, loop | Warm soft hum + gentle bells |
| `ambience_upside_garden` | music, loop | Light wind, birds, leaves |
| `ambience_sleepy_giant` | music, loop | Slow lullaby + soft snoring |
| `ambience_bubble_bay` | music, loop | Underwater ambience + bubbles |
| `ambience_toymaker_workshop` | music, loop | Ticking gears + music box |
| `ambience_starry_library` | music, loop | Quiet page turns + shimmer |
| `ambience_tiny_train_station` | music, loop | Distant train + gentle breeze |
| `ambience_mirror_maze` | music, loop | Glassy resonance pad |
| `ambience_moonlight_attic` | music, loop | Night wind + lonely music box |
| `ui_click` | SFX | Soft wooden click |
| `ui_open` / `ui_close` | SFX | Soft pop / whoosh |
| `interact` | SFX | Gentle tap |
| `door_open` / `door_locked` | SFX | Cozy door creak / locked rattle |
| `collect` | SFX | Pickup chime |
| `hidden_find` | SFX | Sparkle arpeggio |
| `puzzle_success` / `puzzle_fail` | SFX | Soft rising / gentle falling tone |
| `bubble_pop` | SFX | Bubble pop |
| `train_whistle` | SFX | Toy train whistle |
| `memory_reveal` | SFX | Magical shimmer |
| `room_complete` | SFX | Short celebratory jingle |
| `restore` | SFX | Building sparkle / chime |
| `giant_snore` | SFX | Short cartoon snore |

Volumes in the table are the "full" volumes; the Settings screen scales them
(Music slider for `kind = "Music"`, SFX slider for `kind = "SFX"`).

Optional: create a `SoundService` group or change `AudioConfig.FadeTime`
(default 1.2 s) for music cross-fades.

---

## 2. Optional cosmetic extras (Game Passes / Developer Product)

File: `src/ReplicatedStorage/Modules/CosmeticsConfig.lua`

Prices below are **proposals**, not verified Roblox prices.

| Item | Proposed price | Type | Grants (cosmetic flags) |
|---|---:|---|---|
| Supporter Pass | 99 Robux | Game Pass | `supporter_badge`, `door_theme_pastel`, `mallow_glow_gold` |
| Premium Building Decorations | 149 Robux | Game Pass | `decor_premium`, `door_theme_starry` |
| Exclusive Mallow Accessories | 79 Robux | Game Pass | `mallow_scarf`, `mallow_star_clip` |
| Special Door Themes | 99 Robux | Game Pass | `door_theme_rainbow`, `door_theme_midnight` |
| Cosmetic Bundle | 199 Robux | Developer Product | all of the above |

### Setup steps

1. Publish the place (Studio → File → Publish to Roblox).
2. Creator Dashboard → your experience → **Monetization → Passes → Create a Pass**
   for each Game Pass item. Note each **Pass ID**.
3. Monetization → **Developer Products → Create** for the bundle. Note the
   **Product ID**.
4. Paste the numbers into `CosmeticsConfig.lua`:
   ```lua
   supporter_pass = { ..., robuxId = 123456789, ... },
   cosmetic_bundle = { ..., robuxId = 987654321, ... },
   ```
5. Keep `productType` correct (`"GamePass"` vs `"DeveloperProduct"`).
6. Make sure the place has **Third Party Sales** enabled if needed
   (Game Settings → Security).

### How purchases are handled (already implemented)

- `PurchaseRequest` (RemoteFunction) → `PurchaseService.requestPurchase`:
  validates the item, checks ownership, refuses `robuxId = 0`, then opens the
  Roblox prompt on the server.
- Game Pass: after `PromptGamePassPurchaseFinished`, the server re-checks
  `UserOwnsGamePassAsync` before granting flags; returning owners are granted
  on join.
- Developer Product: `MarketplaceService.ProcessReceipt` in `PurchaseService`
  finds the item by Product ID, grants flags idempotently, saves, and only then
  returns `PurchaseGranted`. If the player is missing or data is not loaded it
  returns `NotProcessedYet` so Roblox retries.
- Nothing sold affects gameplay, rooms, rewards or progression.
- Cosmetic flags are stored in `profile.cosmetics` and shown as "Owned" in the
  Cosmetics panel. Applying them as visible world decorations is a future
  polish step (see `docs/ROADMAP.md`).
