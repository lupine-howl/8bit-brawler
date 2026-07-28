# Student guide — adding a character

## Goal

Drop an 8-bit fighter into the game — including **animated sprites** — without rewriting the player controller.

## Before you start

- Godot **4.3+** (standard build)
- Open this project (`project.godot`)

## Recommended path — AnimatedSprite2D / SpriteFrames

1. Copy the template folder:  
   `characters/_template/` → `characters/<your_id>/`
2. Edit `characters/<your_id>/character.tres`:
   - **id** — unique (e.g. `hero_blue`)
   - **display_name** — start screen label
   - **folder_path** — `res://characters/<your_id>`
   - **primary_color** — used if sprites fail to load (and for UI swatches)
3. Open **`characters/<your_id>/sprites/frames.tres`**
   - This is a **SpriteFrames** resource (edit in Godot’s SpriteFrames panel)
4. For each animation name below:
   - Select the anim in the list
   - Add frames from your PNGs **or** use **Add frames from sprite sheet**
   - Set **Speed** (FPS) and whether it **Loops**
5. Register the fighter:
   - Open `scenes/CharacterLibrary.tscn`
   - Append your `character.tres` to the **characters** array
6. Press **F5** → join → pick your fighter → play. You should see your sprites animate.

> Never register `characters/_template/character.tres` itself — copy it first.

### Required animation names

| Anim | Loop? | When it plays |
|------|-------|----------------|
| `idle` | yes | Standing |
| `run` | yes | Moving on ground |
| `jump` | no | Going up |
| `fall` | yes | Falling |
| `shoot` | no | Shooting |
| `melee` | no | Melee |
| `hurt` | no | Optional |
| `win` | yes | Optional |

Names must match **exactly** (lowercase).

### Sprite sheet tips

- Pixel art: in Import dock, set **Filter → Nearest** (no blur)
- Keep frame sizes consistent (e.g. 16×16 or 32×32)
- A horizontal strip per anim works well with “Add frames from sprite sheet”
- Facing left/right is handled in-game (`flip_h`) — draw sprites facing **right**

### Optional shortcuts

- If you only drop `sprites/idle.png`, `run.png`, … (no `frames.tres`), the game builds simple one-frame anims automatically (default ~8 FPS).
- You can point `CharacterData.sprite_frames_path` at any `SpriteFrames` `.tres` if you keep frames outside `sprites/frames.tres`.

## Fast path — color square only

1. Copy `characters/square_red/` (or the template)
2. Edit `character.tres` color / name / id
3. Register in CharacterLibrary  
No sprites needed — you’ll get a colored square.

## Checklist

- [ ] Folder is `characters/<your_id>/` (not `_template`)
- [ ] `character.tres` id is unique; `folder_path` matches
- [ ] `sprites/frames.tres` has anims named `idle` / `run` / …
- [ ] FPS + loop set the way you want
- [ ] Entry added to CharacterLibrary
- [ ] In battle, your sprite plays (not only a square)

## Ability gating (later)

`AbilitySet.force_all_abilities` stays **true** for now — missing anims do **not** disable moves yet. That is deferred to a later slice.

## Tweaking feel

Open `scenes/Player.tscn` → `PlayerController` Inspector exports (speed, jump, cooldowns, …).

## Start screen controls

| Action | Binding (per player) |
|--------|----------------------|
| Join | Any move / jump / shoot |
| Change fighter | Left / Right |
| Ready toggle | Jump |
| Start early | Enter / Shoot (after the 20s timer has started) |

First ready starts a **20s** timer (or all 4 ready). Unique fighters only. Mid-match, an inactive player can press **Jump** to late-join.

## Battle tips

- **F1** new arena · **Esc** menu  
- Melee brown blocks (3 hits) to mine if stuck  

## Where things live

| Thing | Path |
|-------|------|
| Template | `characters/_template/` |
| SpriteFrames to edit | `characters/<id>/sprites/frames.tres` |
| Library registration | `scenes/CharacterLibrary.tscn` |
| Playback code | `scripts/player/PlayerVisual.gd` |
