# Status

**Last updated:** 2026-07-28  
**Current milestone:** M1 complete → next **M2 Combat + power-ups**  
**Next slice:** `slice-06` — Health/stocks + melee  
**Active engine project:** Godot 4.3 — main scene `scenes/Battle.tscn` (procedural)

## Snapshot

| Area | State |
|------|--------|
| Agent docs / workflow | Done (M0) |
| Godot project | Done — 320×180 pixel bootstrap |
| 4-player input | Done — pads + keyboard fallbacks |
| Placeholder players | Done — 4 colored squares |
| Procedural arena | Done — platforms / hazards / springs / seeded spawns |
| Combat | `take_damage` knockback stub; melee/shoot still stubs |
| Power-ups | Buff timers API on player only |
| Character library | Not started |
| Start screen | Not started |
| Student template | Stub guide only |
| Ability gating | Stub present (`force_all_abilities = true`) |

## Recently completed

- `slice-05`: `LevelGenerator` + palette, hazard ticks, springs, Battle integration
- `slice-04`: four-player static Battle + keyboard fallbacks
- `slice-03`: player controller / visual / AbilitySet
- `slice-02`: InputMapSetup
- `slice-01` / `slice-00`: bootstrap + docs

## Blockers

- None

## Playtest notes

- F5 → procedural arena; bottom HUD shows seed
- F1 → regenerate random layout
- Set `Battle.arena_seed` ≥ 0 in Inspector for a fixed layout
- Red tiles tick damage (knockback for now); pink tiles launch upward
