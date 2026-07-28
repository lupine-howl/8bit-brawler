# Status

**Last updated:** 2026-07-28  
**Current milestone:** M4 — Student template + ability gating  
**Next slice:** parking lot / polish  
**Active engine project:** Godot 4.3 — main scene `scenes/StartScreen.tscn`

## Snapshot

| Area | State |
|------|--------|
| Agent docs / workflow | Done (M0) |
| Godot project | Done |
| 4-player input | Done |
| Placeholder players | Done |
| Procedural arena | Done — 3×3 screens, retro BG variety, black borders |
| Combat | Done — follow-cam, chasers, melee mining, death tip/fade |
| Power-ups | Done — S/J/B + invincible / antigrav / autofire |
| Character library | Done — autoload `characters/custom/` (squares disabled) |
| Start screen | Done — unique avatars / 20s timer / sit-outs / late join |
| Student template | Done — `_template` + `sprites/frames.tres` |
| Sprite playback | Done — AnimatedSprite2D via SpriteFrames; square fallback |
| Ability gating | Done — 2+ frames unlocks run / jump / double_jump / climb / shoot / melee |
| Double jump / climb anim | Done |

## Recently completed

- `slice-12`: Ability gating (2+ frames), double jump, climb anim
- Select offset / melee oneshot fixes
- AnimatedSprite2D playback from `sprites/frames.tres`
- `slice-11`: Student character template folder + guide
- Combat / arenas / select flow (M0–M3)

## Blockers

- None

## Playtest notes

- Copy `characters/_template/` → `characters/custom/<id>/`; add **2+ frames** per move to unlock it
- Join with any action; first **ready** starts **20s** countdown (or all 4 ready)
- Inactive players can Jump mid-match to late-join with a random unused fighter
- Camera follows the group; F1 new arena; Esc menu
