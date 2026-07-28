# Characters

| Path | Role |
|------|------|
| `_template/` | Copy source — **not** loaded |
| `custom/<id>/` | Student fighters — **auto-loaded** |
| `square_*` | Color placeholders — **disabled** (toggle `include_builtin_placeholders` on CharacterLibrary) |

## Student workflow

1. Copy `_template/` → `custom/<your_id>/`
2. Edit `character.tres` (`display_name`, `primary_color`) + `sprites/frames.tres`
3. Run — `id` / `folder_path` come from the folder name

Details: [docs/STUDENT_GUIDE.md](../docs/STUDENT_GUIDE.md) and [custom/README.md](custom/README.md).
