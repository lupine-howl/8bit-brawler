# Status

**Last updated:** 2026-07-28  
**Current milestone:** M2 — Combat + power-ups  
**Next slice:** `slice-07` — Projectiles  
**Active engine project:** Godot 4.3 — `scenes/Battle.tscn`

## Snapshot

| Area | State |
|------|--------|
| Agent docs / workflow | Done (M0) |
| Godot project | Done |
| 4-player input | Done |
| Placeholder players | Done |
| Procedural arena | Done |
| Combat | HP + stocks + melee hitboxes; shoot still stub |
| Power-ups | Buff timers API only |
| Character library | Not started |
| Start screen | Not started |
| Student template | Stub guide only |
| Ability gating | Stub (`force_all_abilities = true`) |

## Recently completed

- `slice-06`: `Health`, `MeleeHitbox`, Battle life HUD, KO/respawn/eliminate
- `slice-05`: procedural arena
- `slice-04`…`slice-00`: prior M0/M1 work

## Blockers

- None

## Playtest notes

- Top HUD: `P1 s3 ###` (stocks + HP pips)
- Melee: P1 `J`, P2 `,`, P3 `C`, P4 `[`
- 0 HP → lose stock, respawn; 0 stocks → OUT (hidden)
