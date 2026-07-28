# Vertical slices (agent backlog)

Work **top to bottom**. Only start a slice when its `needs` are `done`.

Status values: `todo` | `in_progress` | `done` | `blocked`

Update this file when you start/finish a slice.

---

## Milestone M0 — Docs & contract

### slice-00 — Agent documentation set
- **status:** `done`
- **needs:** none
- **goal:** Repo has agent entrypoint, product spec, architecture, workflow, conventions, status, decisions, student guide stub.
- **acceptance:**
  - [x] `AGENTS.md` exists and points to docs
  - [x] `docs/WORKFLOW.md` explains slices vs agile
  - [x] Remaining docs listed in README
  - [x] PR opened for this milestone

---

## Milestone M1 — Playable squares on a procedural arena

### slice-01 — Godot project bootstrap
- **status:** `done`
- **needs:** slice-00
- **goal:** Godot 4 project opens with pixel-friendly viewport settings.
- **acceptance:**
  - [x] `project.godot` committed
  - [x] Main scene placeholder set (can be empty Battle or Boot)
  - [x] Stretch / viewport configured for pixel art (nearest)
  - [x] README explains how to open/run in Godot 4
- **touch:** project root, README
- **risk:** low
- **verify:** Open in Godot 4.3 → F5 shows Boot title on dark navy 320×180 (integer-scaled). Headless: `godot --headless --path . --quit-after 2`

### slice-02 — Input map for 4 players
- **status:** `done`
- **needs:** slice-01
- **goal:** P1–P2 keyboard and P3–P4 gamepad actions exist with documented defaults.
- **acceptance:**
  - [x] Prefixed actions `p1_*` … `p4_*` for move/jump/melee/shoot
  - [x] Defaults match PRODUCT_SPEC device split
  - [x] README or docs table lists bindings
- **touch:** `project.godot` and/or `InputMapSetup.gd`
- **risk:** low
- **verify:** Boot logs `InputMap OK: 28 player actions bound`. See `docs/INPUT.md`.

### slice-03 — Placeholder player controller
- **status:** `done`
- **needs:** slice-02
- **goal:** One exported `PlayerController` moves/jumps as a colored square.
- **acceptance:**
  - [x] `CharacterBody2D`-based player scene/script
  - [x] Square visual via `PlayerVisual` seam
  - [x] Core movement `@export`s present (see ARCHITECTURE)
  - [x] Player index selects input prefix
  - [x] `AbilitySet` stub always allows jump (and future abilities)
- **touch:** `scripts/player/*`, player scene
- **risk:** medium (physics feel)
- **verify:** Main scene `PlayerSandbox.tscn` — P1 WASD/Space moves & jumps. Headless prints `PlayerSandbox OK`.

### slice-04 — Four players in a test arena
- **status:** `done`
- **needs:** slice-03
- **goal:** Battle scene runs four independently controlled squares.
- **acceptance:**
  - [x] Four player instances with distinct colors
  - [x] Temporary static floor so physics can be verified
  - [x] All four can move/jump with their devices (or keyboard fallbacks documented if pads absent)
- **touch:** `scenes/Battle.tscn`
- **risk:** low
- **verify:** Main scene `Battle.tscn` — 4 colored squares. Headless prints `Battle OK: 4 players ready…`.

### slice-05 — Procedural one-screen level
- **status:** `done`
- **needs:** slice-04
- **goal:** Replace temp floor with generated platforms, hazards, springs, spawns.
- **acceptance:**
  - [x] Generator builds within fixed camera bounds
  - [x] Platform colors brown/green/white; hazard red; spring pink
  - [x] Hazards apply the agreed damage/kill rule (record in DECISIONS)
  - [x] Springs apply upward impulse (strength exported)
  - [x] Four spawn points used by players
  - [x] Optional seed supported
- **touch:** `scripts/level/*`, Battle scene
- **risk:** medium
- **verify:** F5 Battle — colored blocks, red hazards knock back, pink springs launch. F1 new seed. Headless: `Battle OK: 4 players on procedural arena`.

### slice-05b — Moving platforms + ladders
- **status:** `done`
- **needs:** slice-05
- **goal:** Procedural arenas include moving platforms and climbable ladders.
- **acceptance:**
  - [x] 1–2 moving platforms (AnimatableBody2D, slate teal) with exported speed/counts
  - [x] 1–2 ladders (ochre) climbable with up/down; jump to dismount
  - [x] Player `climb_speed` export
  - [x] Documented in DECISIONS / PRODUCT_SPEC
- **touch:** `scripts/level/*`, `PlayerController.gd`
- **verify:** Slate platforms drift; ochre ladders climb with W/Up/T/I.

---

## Milestone M2 — Combat + power-ups

### slice-06 — Health/stocks + melee
- **status:** `done`
- **needs:** slice-05
- **goal:** Players can melee each other and lose health or stocks.
- **acceptance:**
  - [x] Melee action spawns/enables hitbox when `AbilitySet.can("melee")`
  - [x] Damage API centralized
  - [x] KO / stock loss behavior defined and documented in DECISIONS
  - [x] Minimal HUD shows life state
- **touch:** combat scripts, player, UI
- **risk:** medium
- **verify:** HUD shows `P# s3 ###`. Melee hits reduce `#` pips; at 0 HP stocks drop and fighter respawns.

### slice-07 — Projectiles
- **status:** `done`
- **needs:** slice-06
- **goal:** Shoot fires bullets with exported tuning.
- **acceptance:**
  - [x] `pX_shoot` spawns projectile in facing direction
  - [x] Cooldown respected
  - [x] Projectile damages opponents then despawns
  - [x] Lifetime / speed / damage exported
- **touch:** `Projectile.gd`, player shoot path
- **risk:** low
- **verify:** Shoot with K / `.` / V / `]` — colored bullets fly, damage on hit, despawn. Headless prints `Projectile smoke OK`.

### slice-08 — Power-up spawner
- **status:** `done`
- **needs:** slice-07
- **goal:** Random Speed / Bullets / Jump pickups with ~30s duration.
- **acceptance:**
  - [x] Spawner interval min/max exported
  - [x] Three types apply distinct modifiers
  - [x] Duration default 30s, exported
  - [x] Re-pickup refreshes duration (unless DECISIONS says otherwise)
  - [x] HUD or player tint shows active buff
- **touch:** `scripts/powerups/*`, player buff handling, UI
- **risk:** medium
- **verify:** S/J/B cubes spawn; pickup tints fighter + HUD codes; re-pickup refreshes. Headless: `PowerUp smoke OK`.

---

## Milestone M3 — Library + start screen

### slice-09 — CharacterData + CharacterLibrary
- **status:** `done`
- **needs:** slice-01
- **goal:** Editor-visible library of character resources/nodes.
- **acceptance:**
  - [x] `CharacterData` resource with id, display name, folder, color
  - [x] Library enumerates registered characters
  - [x] At least four V1 placeholder entries (squares)
  - [x] Documented how to register a new entry (pointer to STUDENT_GUIDE)
- **touch:** `scripts/characters/*`, `characters/*`
- **risk:** low
- **verify:** Autoload prints `CharacterLibrary: 4 fighters registered`.

### slice-10 — Start screen select → battle
- **status:** `done`
- **needs:** slice-05, slice-09
- **goal:** Players join, pick library fighters, start a brawl.
- **acceptance:**
  - [x] Start screen lists library characters
  - [x] P1–P4 can select (and show readiness)
  - [x] Battle receives selections and spawns matching colors/data
  - [x] New procedural layout each battle start (or seeded retry)
- **touch:** `StartScreen.tscn`, GameManager, Battle
- **risk:** medium
- **verify:** Main scene StartScreen → ready up → Battle. Esc returns. Headless auto-starts seed=42.

---

## Milestone M4 — Student template + future gating

### slice-11 — Student character template
- **status:** `done`
- **needs:** slice-09
- **goal:** Drop-in folder template + guide for sprites/anims.
- **acceptance:**
  - [x] `characters/_template/` with expected anim names
  - [x] `docs/STUDENT_GUIDE.md` complete enough for a student to add a fighter
  - [x] Placeholder path clearly marked non-production
- **touch:** `characters/_template/**`, student guide
- **risk:** low
- **verify:** Folder `characters/_template/sprites/` has idle/run/jump/double_jump/fall/climb/shoot/melee/hurt/win PNGs; README says do not register; guide Path A/B works.

### slice-12 — Ability gating + double jump + climb
- **status:** `done`
- **needs:** slice-03, slice-11, slice-11b
- **goal:** Unlock moves from SpriteFrames (2+ frames); add double jump + climb anim.
- **acceptance:**
  - [x] `AbilitySet.apply_from_sprite_frames` unlocks when `frame_count >= 2`
  - [x] Square fallback (no frames) keeps full moveset
  - [x] `jump` / `double_jump` / `climb` / `shoot` / `melee` gated
  - [x] Double jump in air; climb plays `climb` on ladders
  - [x] Template includes `climb` + `double_jump` placeholders
  - [x] Documented in STUDENT_GUIDE + DECISIONS
- **touch:** `AbilitySet.gd`, `PlayerController.gd`, `CharacterData.gd`, template, docs
- **verify:** Headless prints `Ability gating smoke OK`.

### slice-11b — SpriteFrames playback (AnimatedSprite2D)
- **status:** `done`
- **needs:** slice-11
- **goal:** Students edit `sprites/frames.tres`; fighters play named anims in battle.
- **acceptance:**
  - [x] Template ships `sprites/frames.tres` with idle/run/jump/double_jump/fall/climb/shoot/melee/hurt/win
  - [x] `PlayerVisual` loads frames (or PNG fallback) onto `AnimatedSprite2D`
  - [x] Square fallback when no frames
  - [x] STUDENT_GUIDE documents SpriteFrames / FPS / loop / sheets
  - [x] Ability gating shipped in slice-12
- **touch:** `PlayerVisual.gd`, `Player.tscn`, `characters/_template/**`, docs
- **verify:** Headless prints `SpriteFrames smoke OK`.

---

## Parking lot (do not implement unless promoted)

- Online multiplayer
- CPU players
- Rolling/multi-screen levels
- Character editor UI inside the game
- Workshop content browser beyond folder drop-in
