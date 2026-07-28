# Custom characters (auto-loaded)

Drop student fighters here. **No CharacterLibrary array editing required.**

## Add one

1. Copy `characters/_template/` → `characters/custom/<your_id>/`
2. Edit `character.tres` (`display_name`, `primary_color`, optional `facing` / `y_offset`)
3. Edit `sprites/frames.tres` — add **2+ frames** on an anim to unlock that move
4. Run the game (F5) — idle plays on the start-screen selector

`id` and `folder_path` are filled automatically from the folder name.

## Rules

- Each subfolder must contain `character.tres`
- Folder name = unique fighter id (not `_template`)
- `characters/_template/` is **never** auto-loaded — always copy it into `custom/`

`demo_blip/` is a tiny example of autoload (colored square). Delete it anytime.
