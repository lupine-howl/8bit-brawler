# Status

**Last updated:** 2026-07-28  
**Current milestone:** M3 — Library + start screen  
**Next slice:** `slice-11` — Student character template  
**Active engine project:** Godot 4.3 — main scene `scenes/StartScreen.tscn`

## Snapshot

| Area | State |
|------|--------|
| Agent docs / workflow | Done (M0) |
| Godot project | Done |
| 4-player input | Done |
| Placeholder players | Done |
| Procedural arena | Done — movers + ladders |
| Combat | Done — HP/stocks, melee, projectiles |
| Power-ups | Done |
| Character library | Done — 4 square CharacterData entries |
| Start screen | Done — select / ready / start → Battle |
| Student template | Guide updated; `_template` still slice-11 |
| Ability gating | Stub (`force_all_abilities = true`) |

## Recently completed

- `slice-09` + `slice-10`: CharacterLibrary + StartScreen select flow (bundled)
- `slice-05b`: moving platforms + ladders
- `slice-08`…`slice-00`: prior work

## Blockers

- None

## Playtest notes

- Boot → roster + P1–P4 slots; Left/Right change fighter; Jump ready; Enter/Shoot starts when all ready
- Battle uses selected colors; Esc → start screen; F1 new arena
