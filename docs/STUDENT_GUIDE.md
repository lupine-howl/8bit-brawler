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
   - For `idle`, `run`, `jump`, `fall`, `shoot`, `melee`, `hurt`, `win`:
     - add frames (PNGs or **Add frames from sprite sheet**)
     - set **Speed (FPS)** and **Loop**
4. Press **F5**. Your fighter is **autoloaded** onto the start screen — idle plays in the selector when frames exist.

> Do **not** leave your fighter in `_template/`. Always copy into `characters/custom/`.  
> `id` and folder path are filled automatically (hidden in the inspector).

### Required animation names

| Anim | Loop? | When it plays |
|------|-------|----------------|
| `idle` | yes | Standing |
| `run` | yes | Moving on ground |
| `jump` | no | Going up |
| `fall` | yes | Falling |
| `shoot` | no | Shooting |
| `melee` | no | Melee |
| `hurt` | no | Optional |
| `win` | yes | Optional |

Names must match **exactly** (lowercase). Draw all frames facing the same way, then set **facing** in `character.tres` to match.

### Sprite sheet tips

- Import dock → **Filter = Nearest** for pixel art
- Keep frame sizes consistent (e.g. 16×16 or 32×32)
- Horizontal strips work well with “Add frames from sprite sheet”

### Shortcuts

- Only `sprites/<name>.png` files (no `frames.tres`) → one-frame anims at ~8 FPS
- No sprites at all → colored square from `primary_color`

## Fast path — color square only

1. Copy `_template/` (or a `square_*` folder) into `characters/custom/<your_id>/`
2. Edit `character.tres` display name + color
3. Run — no sprites required

## Checklist

- [ ] Folder is `characters/custom/<your_id>/` (not `_template`)
- [ ] Folder name is unique (that becomes the id)
- [ ] (Optional) `sprites/frames.tres` edited for FPS / frames
- [ ] Start screen lists your fighter after F5

## How loading works

| Location | Loaded? |
|----------|---------|
| `characters/square_*` | Yes — built-in placeholders |
| `characters/custom/<id>/` | Yes — **automatic** scan (`id` + `folder_path` inferred) |
| `characters/_template/` | **No** — copy source only |

You do **not** need to edit `scenes/CharacterLibrary.tscn`, and you do **not** need to set `id` or `folder_path` in `character.tres`.

## Ability gating (later)

Still deferred — all moves work even if an anim is missing.

## Start screen controls

| Action | Binding (per player) |
|--------|----------------------|
| Join | Any move / jump / shoot |
| Change fighter | Left / Right |
| Ready toggle | Jump |
| Start early | Enter / Shoot (after the 20s timer has started) |

## Battle tips

- **F1** new arena · **Esc** menu · melee blocks (3 hits) to dig out if stuck
