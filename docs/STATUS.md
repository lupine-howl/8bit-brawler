# Status

**Last updated:** 2026-07-28  
**Current milestone:** M4 — Student template + future gating  
**Next slice:** `slice-12` — Ability gating stub wired to visuals  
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
| Power-ups | Done |
| Character library | Done — 4 square CharacterData entries |
| Start screen | Done — unique avatars / 20s timer / sit-outs / late join |
| Student template | Done — `characters/_template/` + STUDENT_GUIDE |
| Ability gating | Stub (`force_all_abilities = true`); scan wiring is slice-12 |

## Recently completed

- `slice-11`: Student character template folder + guide
- Combat fixes: mining probe, bullet world bounds, short melee query
- Melee mining, platform clearance, chasers, 3×3 arenas, select flow
- Prior M0–M3 slices

## Blockers

- None

## Playtest notes

- Copy `characters/_template/` to add a fighter; never register `_template` itself
- Join with any action; first **ready** starts **20s** countdown (or all 4 ready)
- Inactive players can Jump mid-match to late-join with a random unused fighter
- Camera follows the group; F1 new arena; Esc menu
