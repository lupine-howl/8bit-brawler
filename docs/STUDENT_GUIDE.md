# Student guide — adding a character

> Status: **stub**. Filled out when `slice-11` lands. The contract below is intentional and should stay stable.

## Goal

Drop an 8-bit character into the game without rewriting the player controller.

## Planned steps (V1 → post-V1)

1. Copy `characters/_template/` (created in `slice-11`) to `characters/<your_name>/`.
2. Add sprite frames / sprite sheet for the animation names below.
3. Create or edit `character.tres` (`CharacterData`) with display name + colors.
4. Register the character in the **CharacterLibrary** node/resource in the editor.
5. Run the game → select your fighter on the start screen.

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

- **V1:** Library may only contain colored square placeholders; all abilities work.
- **Later:** With ability gating enabled, missing `shoot` / `melee` / etc. disables those moves.

## Tweaking feel

Open the player scene / `PlayerController` and use the Inspector `@export` values (speed, jump, cooldowns, buff multipliers). Prefer exports over editing script constants.
