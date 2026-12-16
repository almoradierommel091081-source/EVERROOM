# EVERROOM — Art and Audio Direction

## Visual pillars

1. **Cute and rounded.** Balls, cylinders, soft frames, cushions, puffy clouds,
   round orbs. No sharp grey boxes left raw.
2. **Pastel with warm light.** Pink, baby blue, lavender, cream, mint and warm
   gold. Dark navy (`Color3.fromRGB(38, 42, 74)`) is reserved for text and
   outlines so the UI stays readable.
3. **Cozy contrast.** The building starts dusty, dim and grey-violet. Each
   restoration adds warm light, color, plants and sparkle. Rooms are brighter
   and each has its own color identity.
4. **Charming detail over complexity.** Signs, plaques, bunting, rugs, mats,
   garland lights, puffy clouds, each room's own themed props.
5. **Soft glow, never harsh neon.** `Neon` material is used only for small
   accents: lamps, stars, orbs, the light beam, symbols.

Avoid: empty grey baseplate areas, flat box rooms, harsh full-room neon,
random scatter, realistic textures, complex particle storms.

## Palette used in code

| Name | RGB | Use |
|---|---|---|
| Navy | 38, 42, 74 | UI text, outlines |
| Cream | 250, 240, 226 | Building shell, plaques |
| Ground floor | 244, 226, 214 | Ground slab |
| Floor 2 | 230, 222, 248 | Second slab |
| Floor 3 | 214, 228, 248 | Third slab |
| Pink / Blue / Lavender / Mint / Gold | 255,190,205 / 178,222,255 / 211,196,255 / 186,236,214 / 255,203,112 | Doors, props, UI accents |
| Dust | 160, 156, 172 | Un-restored dust patches, Memory covers, inactive locks |

Each room has an accent color from `RoomConfig` that tints its door slab, floor
mat, exit frame and UI Memory icon.

## Room identities

| Room | Walls / floor | Signature props |
|---|---|---|
| Welcome Room | sky blue / cream | rugs, cushions, toadstool, garland lights, clouds |
| Cloud Kitchen | pink-cream / cream | stove, fridge, island with three bowls, floating clouds |
| Upside Garden | open sky, low green hedges | floating rock islands, hanging upside-down plants, floating island with a flower |
| Sleepy Giant | lavender / warm cream | huge sleeping giant with nightcap, Zzz sign, keepsakes |
| Bubble Bay | open water island | sand, pastel reef rocks, coral clusters, pumps + bead rings + bubbles |
| Toymaker's Workshop | warm cream / wood | blueprint board, spinning gears, toy shelves, blocks, toy chest |
| Starry Library | night lavender | tall shelves, floating books, drifting stars, glowing symbol books |
| Tiny Train Station | sky blue / cream | track network, switches with levers, start button, two stations, toy train |
| Mirror Maze | blue-violet crystal | crystal pillars, floating shards, emitter, mirrors, target crystal, beam |
| Moonlight Attic | deep night lavender | round moon window, moonlight shaft, rafters, trunks, moon dial, locked door |

## Building dressing

- Floating pastel island base and soft clouds outside.
- Sign post near spawn, large EVERROOM title on the south wall.
- Mallow: rounded cream-pink body and head, pink ears and cheeks, dark eyes,
  glowing gold chest core (the only thing that animates: a gentle vertical bob).
- Custom lighting: brightness 2.4, lavender ambient, gentle lavender fog and
  `Atmosphere` haze (`EverroomAtmosphere`).

## UI art direction

- Rounded panels (`UICorner`) with cream fill, soft navy stroke at low opacity.
- Navy text on pastel; **warm gold** for primary actions and Starbits; **cyan**
  for progress fills, active sliders and info pills.
- Fonts: `FredokaOne` for titles, `GothamBold` for buttons/labels,
  `GothamMedium` for body.
- Gentle transitions only: short fades, small pop-ins (disabled by "Reduce
  motion"), toast slides, number bump on Starbits gain. No constant motion.
- Every panel has a responsive `UIScale` so phones get a smaller but readable layout.

## Audio direction (config system in place, IDs are placeholders)

- **Building music:** soft music-box / lo-fi chimes, low volume.
- **Room ambience:** one gentle bed per room (twinkles, kitchen hum, garden wind,
  giant snoring + lullaby, underwater, ticking gears, library shimmer, distant
  whistle, crystal resonance, night wind).
- **SFX:** soft wooden click, door open, locked rattle, pickup chime, hidden
  sparkle, success/fail tones, bubble pop, toy train whistle, Memory reveal,
  room completion, restoration shimmer.

All audio entries live in `src/ReplicatedStorage/Modules/AudioConfig.lua` with
`assetId = ""`. `AudioController` skips empty entries, so the game is fully
playable silently. Setup steps are in `docs/ASSET_SETUP.md`.

## Performance notes

- All geometry uses anchored `Part` instances with `SmoothPlastic`, `Neon`,
  `Glass` or `Metal`; only a few particles emitters exist (stars, orbs, moon
  dust, train smoke).
- The whole world is built once at server start; rooms are ~7–9 rooms apart at
  260-stud spacing to keep sky/fog visibility tidy.
- Bobbing uses one lightweight Heartbeat loop per room only for the few parts
  that float. Timing rooms (4, 5, 8, 9) update only a handful of parts.
