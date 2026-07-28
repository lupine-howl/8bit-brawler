# Student guide — adding a character

## Goal

Drop an 8-bit character into the game without rewriting the player controller.

## V1 steps (colored square / CharacterData)

1. Copy an existing folder, e.g. `characters/square_red/` → `characters/<your_name>/`.
2. Edit `character.tres`:
   - `id` — unique string
   - `display_name` — shown on the start screen
   - `folder_path` — `res://characters/<your_name>`
   - `primary_color` — square color in V1
3. Register it in the library:
   - Open `scenes/CharacterLibrary.tscn`
   - In the Inspector, append your `character.tres` to the **characters** array  
   - (If the array is empty at runtime, the library also tries to load the four built-in square paths.)
4. Run the game → Start Screen lists your fighter → players select with Left/Right.

## Later steps (sprites / anims — slice-11+)

1. Prefer copying `characters/_template/` when it exists.
2. Add sprite frames for the animation names below.
3. Keep `character.tres` + CharacterLibrary registration as above.
4. With ability gating on (post-V1), missing `shoot` / `melee` anims disable those moves.

## Animation names

| Name | Required for ability (post-V1) |
|------|--------------------------------|
| `idle` | Presence / default pose |
| `run` | Ground movement anim (move still works if missing) |
| `jump` | Jump anim |
| `fall` | Optional |
| `shoot` | Ranged attack enabled when gating is on |
| `melee` | Melee attack enabled when gating is on |
| `hurt` | Optional |
| `win` | Optional |

## V1 vs later

- **V1:** Library holds colored square placeholders; all abilities work; color comes from `CharacterData.primary_color`.
- **Later:** Sprites load from `folder_path`; gating can lock moves by missing anims.

## Tweaking feel

Open the player scene / `PlayerController` and use the Inspector `@export` values (speed, jump, climb, cooldowns, buff multipliers). Prefer exports over editing script constants.

## Start screen controls

| Action | Binding (per player) |
|--------|----------------------|
| Join | Any move / jump / shoot |
| Change fighter | Left / Right |
| Ready toggle | Jump |
| Start early | Enter / Shoot (after someone is ready) |

First ready player starts a **20 second** timer. When it ends (or all four seats are ready), the match begins with **only ready players**. Fighters must be unique. During a match, an inactive player can press **Jump** to join with a random unused avatar.
