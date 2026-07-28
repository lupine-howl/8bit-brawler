# Conventions

## Language & engine

- Godot **4.x**, **GDScript**.
- Prefer composition (`PlayerVisual`, `AbilitySet`, `Health`) over giant god-scripts.
- Snake_case for files and functions; PascalCase for class names / scenes.

## Files

- Scenes in `scenes/`, scripts in `scripts/<area>/`, student content in `characters/`.
- One primary responsibility per script.
- Name player input actions `p{n}_{action}`.

## Student-facing seams (do not break casually)

These are teaching hooks — keep them stable:

1. `PlayerController` `@export` tuning surface
2. `characters/` folder drop-in layout
3. `CharacterLibrary` registration path
4. Animation names: `idle`, `run`, `jump`, `fall`, `shoot`, `melee`, `hurt`, `win`
5. `AbilitySet.can(ability)` gate

If you must change a seam, update `docs/STUDENT_GUIDE.md` + `docs/DECISIONS.md` in the same PR.

## Style

- Pixel art: nearest filter, integer scaling, no random anti-aliased world sprites.
- Palette: follow PRODUCT_SPEC block colors; keep player colors distinct.
- UI: minimal; battle HUD only what the slice requires.
- Comments: explain non-obvious game rules, not obvious GDScript.

## Agent edit rules

- One slice per PR branch when practical.
- No drive-by refactors outside the slice touch list.
- Do not add npm/python tooling unless a slice requires it — this is a Godot game.
- Do not commit `.godot/` cache or OS junk; keep `.gitignore` correct once the project exists.
- After implementation, update `STATUS.md` + slice checkboxes.

## Testing expectations (lightweight)

Until automated tests exist:

- Document a **manual verify** blurb in the PR / STATUS for the slice.
- Prefer verifiable behaviors (“P1 WASD moves square”, “pink block launches upward”).

## Git

- Branch names: `cursor/<descriptive-name>-ece3` (cloud agent convention for this repo).
- Commit messages: `slice-NN: short description`.
- Base branch: `main`.
