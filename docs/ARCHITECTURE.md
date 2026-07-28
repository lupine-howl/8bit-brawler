# Architecture

Engine: **Godot 4.x**, GDScript.

## Target layout

```
res://
  AGENTS.md
  README.md
  project.godot
  docs/                          # human + agent contract (this folder)
  scenes/
    StartScreen.tscn
    Battle.tscn
  scripts/
    game/
      GameManager.gd
      InputMapSetup.gd           # or project.godot InputMap only
    level/
      LevelGenerator.gd
      ArenaPalette.gd
    player/
      PlayerController.gd        # physics + exports + actions
      PlayerVisual.gd            # square now; AnimatedSprite2D later
      AbilitySet.gd              # Gates jump/double_jump/climb/shoot/melee (2+ frames)
    characters/
      CharacterData.gd           # Resource
      CharacterLibrary.gd
    combat/
      Projectile.gd
      MeleeHitbox.gd
      Health.gd                  # or stocks — see DECISIONS
    powerups/
      PowerUp.gd
      PowerUpSpawner.gd
  characters/
    _template/
      character.tres
      sprites/                   # idle, run, jump, shoot, melee, …
      README.md                  # short drop-in notes (may point to STUDENT_GUIDE)
    square_p1/ … square_p4/      # optional V1 library entries
```

Agents should create folders as slices need them; do not invent parallel trees.

## System responsibilities

### GameManager

- Owns flow: start screen → battle → (optional) results → restart.
- Passes selected `CharacterData` + optional arena seed into Battle.

### LevelGenerator

- Builds one-screen `TileMap` / static body blocks inside a fixed viewport rect.
- Places platforms, hazards, springs, player spawns, power-up spawn markers.
- Uses `ArenaPalette` color constants (or colored rect/tile sources).

### PlayerController

- `CharacterBody2D` (preferred) with exported movement/combat tuning.
- Reads player index → input actions (`p1_left`, `p1_jump`, …).
- Asks `AbilitySet` before jump / double jump / climb / shoot / melee (2+ anim frames).
- Applies power-up modifiers without hard-coding durations in many places — prefer a small buff component or dictionary on the player.

### PlayerVisual

- Isolates presentation from control.
- V1: `ColorRect` / `Polygon2D` / mesh square.
- Later: load sprites from `CharacterData` path and play named animations.

### CharacterLibrary / CharacterData

- Library is editor-visible (node children and/or Resource list).
- `CharacterData` fields: `display_name`, `primary_color`, `facing`, `y_offset` (student-facing); `id` / `folder_path` inferred for `custom/` drop-ins; optional portrait / sprite_frames_path.
- Select screen uses `CharacterSelectPreview` (idle SpriteFrames or color square).
- Start screen enumerates library entries; Battle spawns players with chosen data.

### Combat

- Melee: short-lived hitbox in facing direction.
- Shoot: spawn `Projectile` with speed/damage/lifetime from exports + buffs.
- Damage routing through a single health/stocks API.

### PowerUpSpawner

- Timer with exported min/max interval.
- Spawns one of Speed / Bullets / Jump at a valid open position.
- Pickup notifies player; player tracks remaining buff time (~30s default).

## Viewport & pixels

- Prefer an integer scale pixel viewport (e.g. 320×180 or 640×360). Record the choice in `DECISIONS.md` when set.
- Camera fixed to arena bounds.
- Texture filter: nearest.

## Input action naming

Use prefixed actions so four players stay unambiguous:

```
p1_left, p1_right, p1_up, p1_down, p1_jump, p1_melee, p1_shoot
p2_…
p3_…
p4_…
```

## Export surface (PlayerController)

Minimum knobs to expose for students:

- `move_speed`, `acceleration`, `friction`
- `jump_velocity`, `coyote_time`, `jump_buffer`
- `gravity_scale`, `max_fall_speed`
- `melee_damage`, `melee_range`, `melee_cooldown`
- `shoot_cooldown`, `bullet_speed`, `bullet_damage`, `bullet_lifetime`
- `max_health` (or stocks)
- `knockback_force`
- Buff multipliers: `speed_buff_mult`, `jump_buff_mult`, `bullet_buff_mult`
- `buff_duration_seconds` (or read from power-up)

## Ability gating stub

```gdscript
# Conceptual — V1 returns true for all
func can(ability: StringName) -> bool:
    if force_all_abilities: # V1 default true
        return true
    return has_animation(ability)
```

Do not remove this seam when implementing V1 squares.

## Scene graph sketch (Battle)

```
Battle
├── Arena (LevelGenerator output)
├── Players
│   ├── Player1
│   ├── Player2
│   ├── Player3
│   └── Player4
├── PowerUpSpawner
├── Projectiles
└── UI (stocks/health, buff timers)
```
