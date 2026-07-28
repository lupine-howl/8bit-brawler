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
| Procedural arena | Done — layered platforms, movers, ladders, springboards |
| Combat | Done — wrap, pit KO, HP/stocks, melee, projectiles |
| Power-ups | Done |
| Character library | Done — 4 square CharacterData entries |
| Start screen | Done — join / 20s select timer / sit-outs |
| Student template | Guide updated; `_template` still slice-11 |
| Ability gating | Stub (`force_all_abilities = true`) |

## Recently completed

- Arena UX polish: wrap, pit KO, 20s select timer, layered platforms, springboards, compact HP bars
- `slice-09` + `slice-10`: CharacterLibrary + StartScreen select flow
- Prior M0–M2 slices

## Blockers

- None

## Playtest notes

- Join with any action; first **ready** starts **20s** countdown; sit-outs don’t spawn
- Wrap on left/right edges; fall out bottom = lose a stock
- Top row: compact HP bars; Esc menu; F1 new arena
