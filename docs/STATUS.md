# Status

**Last updated:** 2026-07-28  
**Current milestone:** M4 — Match loop + student content  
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
| Match loop | Done — timed rounds, scores, LMS, final board, procedural SFX |
| Character library | Done — autoload `characters/custom/` (squares disabled) |
| Start screen | Done — unique avatars / 20s timer / sit-outs / late join |
| Student template | Done — `_template` + `sprites/frames.tres` |
| Sprite playback | Done — AnimatedSprite2D via SpriteFrames; square fallback |
| Ability gating | Done — 2+ frames unlocks run / jump / double_jump / climb / shoot / melee |
| Double jump / climb anim | Done |

## Recently completed

- Bottom world border is a full-width hazard (pit falls hurt)
- Stock-loss respawn stays near the fight (same screen); optional dynamic camera zoom on `ArenaCamera`
- Multi-round match loop, scoring, final leaderboard, procedural SFX
- Invincible / antigrav / autofire power-ups
- Ability gating (2+ frames), double jump, climb anim
- Select / sprite / arena / combat polish (M0–M3)

## Blockers

- None

## Playtest notes

- Copy `characters/_template/` → `characters/custom/<id>/`; add **2+ frames** per move to unlock it
- Splash: `[]` level time, `-/=` rounds; join → ready → fight N arenas → final scores
- Scoring: +1 hit · +5 kill · +10 last standing
- Esc returns to title
