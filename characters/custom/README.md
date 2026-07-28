# Custom characters (auto-loaded)

Drop student fighters here. **No CharacterLibrary array editing required.**

## Add one

1. Copy `characters/_template/` → `characters/custom/<your_id>/`
2. Edit `character.tres` (`display_name`, `primary_color`)
3. Edit `sprites/frames.tres` (or drop PNGs named like the anims)
4. Run the game (F5) — your fighter appears on the start screen

`id` and `folder_path` are filled automatically from the folder name.

## Rules

- Each subfolder must contain `character.tres`
- Folder name = unique fighter id (not `_template`)
- `characters/_template/` is **never** auto-loaded — always copy it into `custom/`

`demo_blip/` is a tiny example of autoload (colored square). Delete it anytime.
