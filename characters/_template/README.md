# Character template (copy me)

Copy this folder into **`characters/custom/`** when adding a student character.  
Do **not** register `_template` itself — it is never auto-loaded.

## Quick start

1. Copy `_template/` → `characters/custom/<your_fighter_id>/`
2. Edit `character.tres`:
   - `display_name`, `primary_color`
   - `facing` (Right/Left) and `y_offset` if needed
3. Open `sprites/frames.tres` and replace frames / set FPS / loop
4. Press **F5** — the fighter is **autoloaded** (idle shows on the select screen). Folder name becomes `id`.

## SpriteFrames tips

- Keep animation names exact: `idle`, `run`, `jump`, `double_jump`, `fall`, `climb`, `shoot`, `melee`, `hurt`, `win`
- Template ships placeholder PNGs + `frames.tres` entries for **all** of those, including `double_jump` and `climb`
- **2+ frames** unlocks that move (`run`, `jump`, `double_jump`, `climb`, `shoot`, `melee`)
- After copying, open `sprites/frames.tres` once and save so texture paths leave `_template`
- Keep all frames facing the same way; set `facing` in `character.tres` to match
- Use `y_offset` to line the feet up with the hitbox
- Import → Filter = **Nearest** for pixel art
- Use “Add frames from sprite sheet” for strip PNGs

## Without frames.tres

If you only drop `sprites/<anim>.png` files (including `double_jump.png` / `climb.png`), the game builds one-frame animations.
If there are no sprites, you get a colored square from `primary_color`.
