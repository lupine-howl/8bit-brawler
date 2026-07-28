# Status

**Last updated:** 2026-07-28  
**Current milestone:** M2 — Combat + power-ups  
**Next slice:** `slice-08` — Power-up spawner  
**Active engine project:** Godot 4.3 — `scenes/Battle.tscn`

## Snapshot

| Area | State |
|------|--------|
| Agent docs / workflow | Done (M0) |
| Godot project | Done |
| 4-player input | Done |
| Placeholder players | Done |
| Procedural arena | Done |
| Combat | HP/stocks, melee, **projectiles** |
| Power-ups | Buff timers API only (spawner next) |
| Character library | Not started |
| Start screen | Not started |
| Student template | Stub guide only |
| Ability gating | Stub (`force_all_abilities = true`) |

## Recently completed

- `slice-07`: Projectile scene + shoot spawn path
- `slice-06`: Health, melee, life HUD
- `slice-05`…`slice-00`: prior work

## Blockers

- None (note: `slice-07` PR targets / stacks on `slice-06` if #7 not merged yet)

## Playtest notes

- Shoot: P1 `K`, P2 `.`, P3 `V`, P4 `]` (or pad B)
- Bullets use player color; hit → `take_damage`; miss → lifetime/off-screen despawn
