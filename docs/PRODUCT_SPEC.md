# Product spec — 8bit-brawler

## Vision

A classroom-friendly local brawler where students can later drop 8-bit character sprites into a library, pick fighters on a start screen, and battle on a procedurally generated single-screen arena.

## Players & input

- Exactly **4** local players in V1.
- **P1 / P2**: keyboard
- **P3 / P4**: game controllers
- Default bindings live in project InputMap (see architecture); document them in README when implemented.

## V1 player fantasy

- Fighters are **procedural colored squares** with physics.
- Squares have **all abilities**: move, jump, melee, shoot.
- Visuals are swappable later via character folders + animations.
- Controllers expose a rich set of `@export` knobs for student tweaking.

## Arena

- **One screen** only (fixed camera, no scroll, no splitscreen).
- Procedurally generated block geometry:
  - Environment / platforms: **brown / green / white**
  - Hazards: **red**
  - Springboards: **pink**
  - Moving platforms: **slate teal**
  - Ladders: **ochre** (climb with up/down)
- Safe-ish spawn points for four players.
- Optional seed for reproducible demos.

## Combat & power-ups

- Melee and projectile attacks.
- Simple health or stocks (choose one in implementation; record in DECISIONS).
- Power-ups spawn on a random interval:
  - Speed
  - Bullets (fire rate / projectile power)
  - Jump height
- Duration default **~30 seconds** (exported).

## Character library (scaffold in V1, fuller later)

- Expandable library of characters represented as nodes/resources in the editor.
- Students add a character by dropping a folder under `characters/custom/` (auto-loaded; id from folder name).
- Start screen reads the library and shows available fighters.
- Players select characters, then brawl.

## Animation contract (students)

Students will eventually author:

| Anim | Purpose |
|------|---------|
| `idle` | Standing |
| `run` | Ground movement |
| `jump` | Ascending / launch |
| `fall` | Optional but recommended |
| `shoot` | Ranged attack |
| `melee` | Close attack |
| `hurt` | Optional feedback |
| `win` | Optional |

**Post-V1 rule (not enforced in V1):** a character only gets abilities for animations that exist.

**V1 rule:** placeholders behave as if every ability animation exists.

## Art direction

- 8-bit retro palette; nearest-neighbor / pixel snap.
- Avoid modern UI chrome, glow-heavy VFX, and non-pixel fonts for world art.
- Distinct player colors so four squares remain readable.

## Explicit non-goals (V1)

- Online / networked multiplayer
- AI opponents
- Scrolling or multi-room levels
- Animation-gated moves (logic stub OK, enforcement not)
- Polished menus beyond start/select + minimal battle HUD
- Complex inventory or progression systems

## Success criteria for V1

1. Launch → select 4 placeholder fighters (or auto-assign) → fight on a new procedural layout.
2. All four input devices can move, jump, melee, and shoot.
3. Hazards and springs affect players as designed.
4. Power-ups appear, apply timed buffs, then expire.
5. A student (or agent) can see where future sprites/anims plug in without rewriting the controller.
