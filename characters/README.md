# Character library folders

Each fighter lives in `characters/<id>/` with a `character.tres` (`CharacterData`).

V1 placeholders:

- `square_red`, `square_cyan`, `square_yellow`, `square_green`

To add a fighter for class work:

1. Copy a placeholder folder (or `_template` when slice-11 lands).
2. Edit `character.tres` (id, display name, color, folder_path).
3. Open `scenes/CharacterLibrary.tscn` and append your `.tres` to the `characters` array **or** rely on folder scan fallbacks documented in `docs/STUDENT_GUIDE.md`.

See `docs/STUDENT_GUIDE.md` for the full contract.
