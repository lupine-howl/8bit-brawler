# Character template (copy me)

Copy this folder into **`characters/custom/`** when adding a student character.  
Do **not** register `_template` itself — it is never auto-loaded.

## Quick start

1. Copy `_template/` → `characters/custom/<your_fighter_id>/`
2. Edit `character.tres`:
   - `display_name`, `primary_color`
3. Open `sprites/frames.tres` and replace frames / set FPS / loop
4. Press **F5** — the fighter is **autoloaded**. Folder name becomes `id`.

## SpriteFrames tips

- Keep animation names exact: `idle`, `run`, `jump`, `fall`, `shoot`, `melee`, `hurt`, `win`
- Draw facing **right** (game flips for left)
- Import → Filter = **Nearest** for pixel art
- Use “Add frames from sprite sheet” for strip PNGs

## Without frames.tres

If you only drop `sprites/<anim>.png` files, the game builds one-frame animations.
If there are no sprites, you get a colored square from `primary_color`.
