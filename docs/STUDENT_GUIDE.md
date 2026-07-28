# Student guide — adding a character

## Goal

Drop an 8-bit fighter into the game — including **animated sprites** — without rewriting code or editing the CharacterLibrary scene.

## Before you start

- Godot **4.3+** (standard build)
- Open this project (`project.godot`)

## Add a fighter (auto-loaded)

1. Copy the template:  
   `characters/_template/` → **`characters/custom/<your_id>/`**  
   (the folder name **is** the fighter id)
2. Edit `characters/custom/<your_id>/character.tres`:
   - **display_name** — start screen label
   - **primary_color** — UI swatch / square fallback color
   - **facing** — `Right` or `Left` (match how your art is drawn)
   - **y_offset** — nudge sprite up/down vs the hitbox in battle (negative = up; select screen stays centered)
3. Open **`sprites/frames.tres`** (SpriteFrames editor in Godot)
   - For each anim you want:
     - add **at least 2 frames** to unlock that move (see gating below)
     - set **Speed (FPS)** and **Loop**
4. Press **F5**. Your fighter is **autoloaded** onto the start screen — idle plays in the selector when frames exist.

> Do **not** leave your fighter in `_template/`. Always copy into `characters/custom/`.  
> `id` and folder path are filled automatically (hidden in the inspector).

### Animation names

| Anim | Loop? | Unlocks / when it plays |
|------|-------|-------------------------|
| `idle` | yes | Standing (presentation) |
| `run` | yes | **Move left/right** (2+ frames required) |
| `jump` | no | **Jump** (2+ frames required) |
| `double_jump` | no | **Double jump** (2+ frames required) |
| `fall` | yes | Falling (presentation) |
| `climb` | yes | **Ladder climb** (2+ frames required) |
| `shoot` | no | **Shoot** (2+ frames required) |
| `melee` | no | **Melee** (2+ frames required) |
| `hurt` | no | Optional presentation |
| `win` | yes | Optional presentation |

Names must match **exactly** (lowercase). Draw all frames facing the same way, then set **facing** in `character.tres` to match.

### Ability gating

Moves unlock from your SpriteFrames:

- An ability is **active only if** its animation exists and has **more than 1 frame**
- Template placeholders are 1 frame each → **locked** until you add frames
- Color-square fighters (no sprites) keep a full moveset for demos

| Ability | Required anim |
|---------|----------------|
| Move (left/right) | `run` |
| Jump | `jump` |
| Double jump | `double_jump` |
| Climb | `climb` |
| Shoot | `shoot` |
| Melee | `melee` |

### Sprite sheet tips

- Import dock → **Filter = Nearest** for pixel art
- Keep frame sizes consistent (e.g. 16×16 or 32×32)
- Horizontal strips work well with “Add frames from sprite sheet”

### Shortcuts

- Only `sprites/<name>.png` files (no `frames.tres`) → one-frame anims at ~8 FPS (still locked until you add a second frame in frames.tres)
- No sprites at all → colored square from `primary_color` (all moves available)

## Fast path — color square only

1. Copy `_template/` (or a `square_*` folder) into `characters/custom/<your_id>/`
2. Edit `character.tres` display name + color
3. Delete or ignore `sprites/` if you want a square
4. Run — full moveset, no sprites required

## Checklist

- [ ] Folder is `characters/custom/<your_id>/` (not `_template`)
- [ ] Folder name is unique (that becomes the id)
- [ ] Moves you want have **2+ frames** in `sprites/frames.tres`
- [ ] Start screen lists your fighter after F5

## How loading works

| Location | Loaded? |
|----------|---------|
| `characters/square_*` | **No** — kept on disk, disabled (`include_builtin_placeholders`) |
| `characters/custom/<id>/` | Yes — **automatic** scan (`id` + `folder_path` inferred) |
| `characters/_template/` | **No** — copy source only |

You do **not** need to edit `scenes/CharacterLibrary.tscn`, and you do **not** need to set `id` or `folder_path` in `character.tres`.

## Start screen controls

| Action | Binding (per player) |
|--------|----------------------|
| Join | Any move / jump / shoot |
| Change fighter | Left / Right |
| Ready toggle | Jump |
| Start early | Enter / Shoot (after the 20s timer has started) |
| Level length | `[` / `]` (30–120s) |
| Round count | `-` / `=` (1–5) |

### Scoring

| Event | Points |
|-------|--------|
| Hit | +1 |
| Kill (stock lost) | +5 |
| Last man standing | +10 |

Play N rounds (new arena each time), then a final leaderboard, then back to the title.

## Battle tips

- **F1** new arena · **Esc** menu · melee blocks (3 hits) to dig out if stuck
- Double jump: press Jump again in the air (if unlocked)
- Climb: Up/Down on ladders (if unlocked)

### Power-ups

| Code | Effect | Default time |
|------|--------|--------------|
| S | Speed | 30s |
| J | Jump | 30s |
| B | Stronger bullets | 30s |
| I | Invincible (gold pulse) | 30s |
| G | Antigrav — float, Up/Down fly | 10s |
| F | Autofire — rapid shots | 5s |
