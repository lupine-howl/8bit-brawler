# Character library folders

Each fighter lives in `characters/<id>/` with a `character.tres` (`CharacterData`).

## Template (copy source — not playable)

`characters/_template/` is the **student drop-in template**.  
Copy it to a new folder; **do not** add `_template/character.tres` to the library.

## V1 placeholders (registered)

- `square_red`, `square_cyan`, `square_yellow`, `square_green`

## Add a fighter

1. Copy `characters/_template/` → `characters/<your_id>/` (or copy a square placeholder).
2. Edit `character.tres` (id, display name, color, folder_path).
3. Open `sprites/frames.tres` — add frames, set FPS / loop for `idle`, `run`, `jump`, …
4. Open `scenes/CharacterLibrary.tscn` and append your `.tres` to the `characters` array.

Full steps: [docs/STUDENT_GUIDE.md](../docs/STUDENT_GUIDE.md).
