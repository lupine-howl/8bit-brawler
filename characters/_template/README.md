# Character template — **not a playable fighter**

Copy this folder when adding a new student character.  
**Do not** register `character.tres` in `CharacterLibrary` as-is.

## Quick start (animated sprites)

1. Copy `_template/` → `characters/<your_fighter_id>/`
2. Edit `character.tres` (`id`, `display_name`, `folder_path`, `primary_color`)
3. Open **`sprites/frames.tres`** in Godot (SpriteFrames editor)
4. For each animation (`idle`, `run`, `jump`, `fall`, `shoot`, `melee`, `hurt`, `win`):
   - add / replace frames (from PNGs or a sprite sheet)
   - set **Speed (FPS)** and **Loop**
5. Register your new `character.tres` in `scenes/CharacterLibrary.tscn`
6. See [docs/STUDENT_GUIDE.md](../../docs/STUDENT_GUIDE.md)

## Animation names (must match)

| Name | Typical loop | Notes |
|------|--------------|--------|
| `idle` | yes | Standing / default |
| `run` | yes | Ground movement |
| `jump` | no | Jump ascent |
| `fall` | yes | Falling |
| `shoot` | no | Ranged attack |
| `melee` | no | Melee attack |
| `hurt` | no | Optional |
| `win` | yes | Optional |

`PlayerVisual` plays these names via `AnimatedSprite2D`. If `frames.tres` is missing, it will try `sprites/<name>.png` as single-frame anims. If neither exists, the fighter stays a colored square (`primary_color`).

## Ability gating

Still **deferred** — all moves work in V1 even if an anim is missing. Gating comes later (`slice-12`).

## Placeholder art

PNGs in `sprites/` and the starter `frames.tres` are placeholders for class. Replace them with your pixel art.
