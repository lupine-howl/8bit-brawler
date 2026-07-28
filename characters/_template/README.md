# Character template — **not a playable fighter**

Copy this folder when adding a new student character.  
**Do not** register `character.tres` in `CharacterLibrary` as-is.

## Quick start

1. Copy `_template/` → `characters/<your_fighter_id>/`
2. Edit `character.tres` (`id`, `display_name`, `folder_path`, `primary_color`)
3. Replace PNGs in `sprites/` with your 8-bit art (keep the **file names**)
4. Register your new `character.tres` in `scenes/CharacterLibrary.tscn`
5. Follow [docs/STUDENT_GUIDE.md](../../docs/STUDENT_GUIDE.md)

## Expected animation file names

| File | Used for |
|------|----------|
| `sprites/idle.png` | Standing / default |
| `sprites/run.png` | Ground movement |
| `sprites/jump.png` | Jump launch / ascent |
| `sprites/fall.png` | Falling (optional but recommended) |
| `sprites/shoot.png` | Ranged attack (gated post-V1) |
| `sprites/melee.png` | Melee attack (gated post-V1) |
| `sprites/hurt.png` | Damage flash (optional) |
| `sprites/win.png` | Victory pose (optional) |

V1 still draws a **colored square** from `primary_color`. Sprites here are the contract for later visual wiring / ability gating (`slice-12`).

## Placeholder art

The PNGs in `sprites/` are tiny marked placeholders (not production art). Replace them before showing work in class.
