# Custom characters (auto-loaded)

Drop student fighters here. **No CharacterLibrary array editing required.**

## Add a fighter

1. Copy `characters/_template/` → `characters/custom/<your_id>/`
2. Edit `character.tres` (`id`, `display_name`, `folder_path`, `primary_color`)
   - Suggested `folder_path`: `res://characters/custom/<your_id>`
3. Edit `sprites/frames.tres` (frames, FPS, loop) — see `docs/STUDENT_GUIDE.md`
4. Run the game. Your fighter appears on the start screen automatically.

## Rules

- Each subfolder must contain `character.tres`
- `id` must be unique (not `_template`)
- `characters/_template/` is **never** auto-loaded — always copy it into `custom/`

`demo_blip/` is a tiny example of autoload (colored square). Delete it anytime.
