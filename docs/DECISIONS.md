# Decisions (ADR-lite)

Add newest entries at the top. Keep each entry short. Agents must not reverse a decision without a new entry.

---

## 2026-07-28 — Bottom world border is a hazard

- **Decision:** The bottom arena border stays a solid collider but is painted hazard-red and covered by a full-width `HazardBlock` (`BottomHazard`). Pit gaps drop fighters onto damage ticks.
- **Why:** Safe pit landings removed tension from the brown floor gaps.

## 2026-07-28 — Near-fight respawn + optional dynamic camera zoom

- **Decision:** On stock loss, respawn on a walkable tile near the death position (prefer same 320×180 screen) via `LevelGenerator.pick_respawn_near`. `ArenaCamera` exposes `dynamic_zoom_enabled` (default off) to ease zoom out/in from player span.
- **Why:** Fixed corner respawns yanked the shared follow-cam across the 9-screen arena; zoom is opt-in for classroom feel tests.

## 2026-07-28 — Multi-round match: timer, scores, leaderboard, procedural SFX

- **Decision:** Matches run N rounds (default 3, splash-configurable). Each round ends on timer (default 60s) or last-man-standing. Scoring: +1 hit, +5 kill (stock loss), +10 LMS. Round results → next arena → final leaderboard → splash. Procedural beeps via `Sfx` autoload (no sample files).
- **Why:** Gives the class a complete play loop without needing art/audio assets.

## 2026-07-28 — Extra power-ups: invincible / antigrav / autofire

- **Decision:** Add pickups `I` invincible (30s, gold pulse ring), `G` antigrav (10s, lift then Up/Down fly, no gravity), `F` autofire (5s, continuous rapid shots). Per-type default durations live on `PowerUp.DEFAULT_DURATIONS`.
- **Why:** More classroom toy moments without new systems; reuses existing buff timers + visual tint path.

## 2026-07-28 — Battle smoke tests are headless-only

- **Decision:** Projectile / power-up / mining / sprite / damage smokes in `Battle.gd` run only when `DisplayServer` is headless. Power-up smoke clears buffs afterward.
- **Why:** The speed-buff smoke left a cyan tint on P1 for ~30s in normal play.

## 2026-07-28 — Hide builtin squares; gate run/movement

- **Decision:** `CharacterLibrary.include_builtin_placeholders` defaults **false** (square_* folders kept on disk). Horizontal movement requires a `run` anim with ≥ 2 frames (same gating rule as other moves).
- **Why:** Class play should be student fighters only; movement joins the anim-unlock loop.

## 2026-07-28 — Ability gating by 2+ frames; double jump; climb anim

- **Decision:** Gated abilities (`run`, `jump`, `double_jump`, `climb`, `shoot`, `melee`) unlock only when that SpriteFrames animation has **≥ 2 frames**. Color-square fighters (no frames) keep a full default moveset. Climbing plays `climb` (not `run`). Double jump consumes one air jump when `double_jump` is unlocked.
- **Why:** Gives students a clear “finish the anim to earn the move” loop; 1-frame template stubs stay locked on purpose.

## 2026-07-28 — Select preview ignores y_offset; oneshot attack anims

- **Decision:** Character select portraits stay centered (ignore battle `y_offset`, scale-to-fit). `PlayerVisual.play_oneshot` locks melee/shoot/hurt until the anim duration ends so locomotion cannot overwrite them.
- **Why:** Battle offsets pushed portraits out of the select slot; a 0.12s melee lock was shorter than real attack anims (and shoot had no lock).

## 2026-07-28 — Character facing, y_offset, select-screen idle

- **Decision:** `CharacterData` exposes `facing` (Right/Left) and `y_offset`. `PlayerVisual` flips relative to art facing and offsets the sprite. Start screen previews play `idle` via `CharacterSelectPreview` when SpriteFrames exist.
- **Why:** Student art may face left; feet often need a 1–2px nudge vs the 12×12 hitbox; color-only swatches made select hard to read once sprites existed.

## 2026-07-28 — Hide id / folder_path from CharacterData inspector

- **Decision:** `id` and `folder_path` use `@export_storage` (serialized, not shown in the Inspector). `CharacterLibrary` always fills them from the character folder.
- **Why:** Students were still seeing (and wondering about) those fields after inference landed.

## 2026-07-28 — Infer custom fighter id + folder_path from folder

- **Decision:** For `characters/custom/<folder>/`, `CharacterLibrary` always sets `id` = folder name and `folder_path` = that folder. Students only edit `display_name` / `primary_color` (plus sprites).
- **Why:** Asking students to re-type paths and ids was redundant and error-prone once drop-in autoload existed.

## 2026-07-28 — Autoload student fighters from `characters/custom/`

- **Decision:** Student characters live under **`res://characters/custom/<id>/`** with a `character.tres`. `CharacterLibrary` scans that folder at startup and appends them. Built-in `square_*` stay in the library scene export. `_template` is never scanned.
- **Why:** Editing the CharacterLibrary `characters` array in the inspector confused the class workflow.
- **Implications:** Students only copy a folder + edit tres/frames; no scene registration step.

## 2026-07-28 — AnimatedSprite2D + SpriteFrames for students

- **Decision:** Fighters play art through `PlayerVisual` → `AnimatedSprite2D` using a per-character **`sprites/frames.tres`** (`SpriteFrames`) with anim names `idle` / `run` / `jump` / `fall` / `shoot` / `melee` / `hurt` / `win`. Students edit frames, FPS, and loop in Godot’s SpriteFrames editor. Fallback: build one-frame anims from `sprites/<name>.png`, then colored square. **Ability gating remains deferred** (`force_all_abilities` stays true).
- **Why:** Best classroom fit — named anims match the existing contract; sheets/PNGs both work; no AnimationPlayer complexity.
- **Implications:** Square placeholders keep working without frames. Template ships a starter `frames.tres`.

## 2026-07-28 — Student character template (`slice-11`)

- **Decision:** Ship `characters/_template/` with named placeholder PNGs (`idle`, `run`, `jump`, `fall`, `shoot`, `melee`, `hurt`, `win`) and a non-playable `character.tres`. Students **copy** the folder; `_template` is never registered in `CharacterLibrary`.
- **Why:** Clear drop-in contract for class art before sprite playback / ability gating (`slice-12`).
- **Implications:** Squares remain the fallback; template now also includes `frames.tres` for AnimatedSprite2D.

## 2026-07-28 — Melee mining of platform tiles

- **Decision:** Melee swings also hit **mineable** brown platform tiles. Each tile fades over hits and breaks after **3** swings. World-border slabs are not mineable. Hits resolve via a **short physics shape query + cell probe** (not a lingering Area2D), and bullets despawn using the **3×3 world bounds** (not the old 320px edge).
- **Why:** Lets stuck players dig a path without regenerating the arena. Area2D overlap was unreliable for static tiles and could read as long-range; projectiles were dying at x>336.

## 2026-07-28 — Minimum walk clearance between shelves

- **Decision:** Floating shelves / bridges require **3 empty tiles** of headroom above (and may not sit within 3 tiles above another walkable surface). Player body is 12px ≈ 2 tiles; the extra tile keeps ladder exits usable.
- **Why:** Playtests showed platforms stacked so tightly fighters couldn’t stand or pass between them.

## 2026-07-28 — Retro BG variety, chasers, death tip, smooth cam

- **Decision:** Each seed picks a dark **retro background** from a fixed palette (fighters stay bright). Camera uses **exponential follow + pixel snap** (and physics interpolation) instead of fighting Camera2D built-in smoothing. **Chaser** enemies spawn around the map with a detection zone; they slowly pursue, deal heavy contact damage, and **explode on walls** carving nearby destructible tiles. On stock loss / elimination, fighters **tip ±90° then fade** before respawn/removal.
- **Why:** Same navy every fight felt flat; scroll stuttered; the map needed a pressure NPC; deaths read better with a short animation.

## 2026-07-28 — 3×3 screen arena + follow camera

- **Decision:** Arenas are **3×3 viewports** (960×528 tile world). Camera follows the **average** active player position, clamped to the world. Players **cannot leave the camera** on the left/right. A near-black **physical border** fences all four world edges (hard top included). **No screen wrap** and **no pit KO**.
- **Why:** One-screen fights felt small; wrap/pit death fought the larger exploration fantasy.
- **Implications:** HUD stays viewport-locked via CanvasLayer; F1 still regenerates a full 9-screen map.

## 2026-07-28 — Ladder sides, flush springs, pulsing hazards

- **Decision:** Access ladders sit **beside** shelves (not under their center) so climbers can step off. Springboards are recessed so the dark pink pad is **flush** with the platform top. Hazards are **2–5 tiles wide** (smaller more likely) and **pulse** red/orange.
- **Why:** Centered ladders blocked exits; raised trampolines read as tall caps; 1-tile static hazards were easy to miss.

## 2026-07-28 — Accessible arenas, unique avatars, late join

- **Decision:** Static platforms are **1-tile-high brown** blocks (no green layer). Generator always adds randomized side **mountain/hill** and/or **tall ladder** vertical access, then ensures every floating shelf has a path (ladder, spring, steps, or normal jump). Some shelves may require a spring or jump buff. Select timer: first ready starts **20s**; match starts when the timer ends or all **4** seats are ready (not when only the joined subset is ready). Mid-match, an inactive player can **Jump** to late-join with a **random unused** avatar. Title screen + late join enforce **unique** character picks.
- **Why:** Playtests showed unreachable shelves, duplicate avatars, and the “all joined ready” rule ending select as soon as a solo player readied.
- **Implications:** Sit-outs still work; late joiners appear at a spawn point with full stocks.

## 2026-07-28 — Arena wrap / pit KO / select timer

- **Decision (superseded for wrap/pit):** Originally players wrapped left↔right and pit-fell for a stock. **Superseded by “3×3 screen arena + follow camera”.** Springs remain short wide pink pads. Start screen: first ready starts a **20s** timer; only ready players enter the match.
- **HUD:** Compact colored HP bars + stock pips in one top row (no instructional header text).

## 2026-07-28 — CharacterLibrary autoload + StartScreen main scene

- **Decision:** `CharacterData` resources live under `characters/<id>/character.tres`. `scenes/CharacterLibrary.tscn` is an **autoload** with an exported `characters` array (four V1 squares pre-filled). `GameManager` autoload holds P1–P4 selections. Main scene is **StartScreen**.
- **Why:** Built-in squares stay in the editor array; student fighters drop into `custom/` and are scanned. Select flow stays separate from Battle.
- **Battle:** reads selections and calls `PlayerController.apply_character_data()` (color for V1). Esc returns to start; F1 still regenerates arena.

## 2026-07-28 — Moving platforms + ladders in procedural arenas

- **Decision:** Generator places 1–2 **AnimatableBody2D** moving platforms (slate teal) and 1–2 **ladder Area2D** volumes (ochre). Players climb with up/down; jump leaves the ladder. Movers use ping-pong travel (mostly horizontal, sometimes vertical).
- **Why:** More expressive single-screen brawls without scrolling.
- **Exports:** `moving_platform_*`, `ladder_count_*`, player `climb_speed`.

## 2026-07-28 — Power-up re-pickup refreshes duration

- **Decision:** Speed / Jump / Bullets pickups last **30s** (exported). Picking up the same type again **refreshes** that timer (no stacking multipliers).
- **Why:** Simple classroom rule; matches existing `apply_buff` timers.
- **Feedback:** player square tint + HUD codes `S`/`J`/`B`.

## 2026-07-28 — Projectiles are Area2D bullets in facing direction

- **Decision:** `scenes/Projectile.tscn` + `Projectile.gd`; players spawn into Battle `Projectiles` node.
- **Why:** Simple teaching hook; uses existing `take_damage()`; speed/damage/lifetime come from player `@export`s (buff mult applies).

## 2026-07-28 — HP + stocks; last fighter standing

- **Decision:** Each player has **HP** (`Health.max_health`, default 3) and **stocks** (default 3). Damage reduces HP; at 0 HP lose 1 stock, refill HP, respawn. At 0 stocks → eliminated. **Win:** last non-eliminated player (enforced later if needed; state is tracked now).
- **Why:** Clear classroom HUD (`s3 ###`); hazards/melee/bullets share `take_damage()`.
- **Melee:** `MeleeHitbox` Area2D enabled briefly when `AbilitySet.can("melee")`.

## 2026-07-28 — Hazards deal damage ticks (not instant KO)

- **Decision:** Red hazard tiles apply **periodic damage ticks** via `Area2D` → `PlayerController.take_damage()`.
- **Why:** Teaches a reusable damage API for melee/bullets in M2; instant KO is harsh on small arenas.
- **V1 now:** Knockback + short invulnerability; HP/stocks subtraction lands in `slice-06`.
- **Springs:** Pink boards call `apply_spring(impulse_y)` with exported strength (default `-280`).

## 2026-07-28 — Procedural arena uses 8×8 block generator

- **Decision:** `LevelGenerator` builds StaticBody/ColorRect blocks in 320×180 (40×22 tiles of 8px), not TileMap (for now).
- **Why:** Clearest palette teaching hook; easy for students to read generated nodes.
- **Seed:** `Battle.arena_seed` (`-1` = random); F1 regenerates. Reproducible when seed ≥ 0.

## 2026-07-28 — Player presentation via PlayerVisual seam

- **Decision:** `PlayerController` owns physics/input; `PlayerVisual` owns the square (later sprites/anims); `AbilitySet` gates actions.
- **Why:** Students can swap art without rewriting movement; ability gating can land without controller rewrites.
- **V1:** Polygon2D square; `force_all_abilities = true`.

## 2026-07-28 — InputMap via InputMapSetup autoload

- **Decision:** Bind `p1_*`…`p4_*` in code (`scripts/game/InputMapSetup.gd` autoload), not only in `project.godot` `[input]` blobs.
- **Why:** Easier for agents/students to read and tweak; avoids fragile serialized InputEvent entries.
- **Defaults:** P1 WASD/Space/J/K; P2 arrows/Enter/,/.; P3/P4 gamepads 0/1 with A/X/B + D-pad/stick.

## 2026-07-28 — Viewport is 320×180 with integer scale

- **Decision:** Base viewport **320×180**, window override 1280×720, stretch mode `viewport` + aspect `keep` + scale_mode `integer`, canvas texture filter **Nearest**.
- **Why:** Classic 16:9 pixel playground; integer scale keeps blocks crisp on classroom projectors.
- **Implications:** Level generator and UI should author in 320×180 space.

## 2026-07-28 — Spec-driven slices over classic agile

- **Decision:** Manage work with ordered vertical slices + living STATUS, not Scrum sprints.
- **Why:** Agents need unambiguous acceptance criteria and resumable state; sprint ceremony doesn’t help.
- **See:** `docs/WORKFLOW.md`

## 2026-07-28 — Engine is Godot 4 + GDScript

- **Decision:** Build in Godot 4.x with GDScript.
- **Why:** Node tree + `@export` + AnimationPlayer/AnimatedSprite2D match the classroom “drop in sprites / tweak exports” goals.
- **Implications:** No Unity/Unreal parallel implementation unless a future decision replaces this.

## 2026-07-28 — V1 placeholders have all abilities

- **Decision:** Square fighters can move, jump, melee, and shoot regardless of animations.
- **Why:** V1 is for gameplay/systems testing before student art exists.
- **Follow-up:** `slice-12` adds gating behind `force_all_abilities` (default true).

## 2026-07-28 — Single-screen arenas only

- **Decision:** Fixed camera, one screen, no splitscreen.
- **Why:** Matches the stated V1 scope and keeps procedural generation simple for class demos.

## Open decisions (resolve during implementation)

Record the choice here when implemented:

1. ~~Viewport resolution~~ → **320×180** (see above)
2. ~~Damage model~~ → **HP + stocks** (see above)
3. ~~Hazard behavior~~ → **damage ticks** (see above)
4. ~~Win condition~~ → **last fighter standing** (see above)
5. Whether power-up re-pickup stacks or refreshes (lean: refresh)
