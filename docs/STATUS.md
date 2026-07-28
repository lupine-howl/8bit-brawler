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
| Procedural arena | Done — 1-high brown, mountain/ladder access, movers, springs |
| Combat | Done — wrap, pit KO, HP/stocks, melee, projectiles |
| Power-ups | Done |
| Character library | Done — 4 square CharacterData entries |
| Start screen | Done — unique avatars / 20s timer / sit-outs / late join |
| Student template | Guide updated; `_template` still slice-11 |
| Ability gating | Stub (`force_all_abilities = true`) |

## Recently completed

- Accessible arenas (1-high brown, mountain/ladder, path guarantees), fixed 20s select timer, unique avatars, mid-match Jump-to-join
- Arena UX polish: wrap, pit KO, springboards, compact HP bars
- `slice-09` + `slice-10`: CharacterLibrary + StartScreen select flow
- Prior M0–M2 slices

## Blockers

- None

## Playtest notes

- Join with any action; first **ready** starts **20s** countdown (or all 4 ready); sit-outs don’t spawn
- Inactive players can press **Jump** in battle to late-join with a random unused fighter
- No two players share an avatar on the title screen or on late join
- Wrap on left/right edges; fall out bottom = lose a stock
- Top row: compact HP bars; Esc menu; F1 new arena
