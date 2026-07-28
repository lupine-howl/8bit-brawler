# Character template — **not a playable fighter**

Copy this folder into **`characters/custom/`** when adding a student character.  
It is **never** auto-loaded from here.

## Quick start

1. Copy `_template/` → `characters/custom/<your_fighter_id>/`
2. Edit `character.tres`:
   - `id`, `display_name`, `primary_color`
   - `folder_path` = `res://characters/custom/<your_fighter_id>`
3. Open **`sprites/frames.tres`** (SpriteFrames editor)
   - For `idle`, `run`, `jump`, `fall`, `shoot`, `melee`, `hurt`, `win`:
     - add frames (PNGs or a sprite sheet)
     - set **Speed (FPS)** and **Loop**
4. Press **F5** — the fighter is **autoloaded**. No CharacterLibrary array step.

See [docs/STUDENT_GUIDE.md](../../docs/STUDENT_GUIDE.md).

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

Draw sprites facing **right**. Ability gating is still deferred (all moves work in V1).
