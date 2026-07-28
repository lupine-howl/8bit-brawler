# Student guide — adding a character

## Goal

Drop an 8-bit fighter into the game without rewriting the player controller.

## Before you start

- Godot **4.3+** (standard build)
- Open this project (`project.godot`)
- Know your player controls (see bottom of this page)

## Path A — V1 colored square (fastest)

Use this when you only need a unique name/color on the start screen.

1. Copy a placeholder folder, e.g.  
   `characters/square_red/` → `characters/<your_id>/`  
   **or** copy `characters/_template/` and ignore the sprites for now.
2. Edit `characters/<your_id>/character.tres` in Godot’s Inspector:
   - **id** — unique string (e.g. `hero_blue`)
   - **display_name** — shown on the start screen
   - **folder_path** — must be `res://characters/<your_id>`
   - **primary_color** — square color in V1
3. Register it:
   - Open `scenes/CharacterLibrary.tscn`
   - Select the `CharacterLibrary` root
   - In the Inspector, grow the **characters** array and assign your `character.tres`
4. Press **F5**. On the start screen, join → Left/Right until your name appears → Jump to ready.

> Never register `characters/_template/character.tres` itself. It is a copy source only.

## Path B — Template with sprite slots (recommended for class art)

1. Copy the whole template:  
   `characters/_template/` → `characters/<your_id>/`
2. Edit `character.tres` as in Path A (`id`, `display_name`, `folder_path`, `primary_color`).
3. Replace every PNG in `characters/<your_id>/sprites/` with your pixel art.  
   **Keep the file names** listed below.
4. Register your `character.tres` in `scenes/CharacterLibrary.tscn` (same as Path A).
5. Run and select your fighter.

V1 still renders a **colored square** using `primary_color`. Your sprites establish the animation contract for later (`PlayerVisual` + ability gating in `slice-12`).

## Animation / file contract

| File | Anim name | Notes |
|------|-----------|--------|
| `sprites/idle.png` | `idle` | Default pose |
| `sprites/run.png` | `run` | Ground movement |
| `sprites/jump.png` | `jump` | Jump / ascent |
| `sprites/fall.png` | `fall` | Optional but recommended |
| `sprites/shoot.png` | `shoot` | Needed for shoot when gating is on |
| `sprites/melee.png` | `melee` | Needed for melee when gating is on |
| `sprites/hurt.png` | `hurt` | Optional |
| `sprites/win.png` | `win` | Optional |

**V1 rule:** all abilities work for every registered fighter.  
**Later rule (not enforced yet):** missing `shoot` / `melee` (etc.) can disable those moves when `AbilitySet.force_all_abilities` is turned off.

## Checklist

- [ ] Folder is `characters/<your_id>/` (not `_template`)
- [ ] `character.tres` id is unique
- [ ] `folder_path` matches the folder
- [ ] Entry added to `CharacterLibrary` **characters** array
- [ ] Fighter appears on the start screen
- [ ] (Art path) sprite filenames match the table exactly

## Tweaking feel

Open `scenes/Player.tscn` / `PlayerController` and use Inspector `@export` values (speed, jump, climb, cooldowns, buff multipliers). Prefer exports over editing script constants.

## Start screen controls

| Action | Binding (per player) |
|--------|----------------------|
| Join | Any move / jump / shoot |
| Change fighter | Left / Right |
| Ready toggle | Jump |
| Start early | Enter / Shoot (after the 20s timer has started) |

First ready player starts a **20 second** timer. When it ends (or all four seats are ready), the match begins with **only ready players**. Fighters must be unique. During a match, an inactive player can press **Jump** to join with a random unused avatar.

## Battle tips (for testing your fighter)

- **F1** — new arena seed  
- **Esc** — back to start screen  
- Melee brown blocks to mine (3 hits) if you get stuck  
- Inactive seats can late-join with Jump  

## Where things live

| Thing | Path |
|-------|------|
| Template (copy me) | `characters/_template/` |
| Your fighter | `characters/<your_id>/` |
| Library registration | `scenes/CharacterLibrary.tscn` |
| Data script | `scripts/characters/CharacterData.gd` |
| Ability gate (V1 forced on) | `scripts/player/AbilitySet.gd` |
