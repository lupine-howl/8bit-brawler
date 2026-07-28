# Status

**Last updated:** 2026-07-28  
**Current milestone:** M1 — Playable squares on a procedural arena  
**Next slice:** `slice-04` — Four players in a test arena  
**Active engine project:** Godot 4.3 — main scene `scenes/PlayerSandbox.tscn`

## Snapshot

| Area | State |
|------|--------|
| Agent docs / workflow | Done (M0) |
| Godot project | Done — 320×180 pixel bootstrap |
| 4-player input | Done — `InputMapSetup` autoload |
| Placeholder players | Done — one square in PlayerSandbox (exports + AbilitySet) |
| Procedural arena | Not started |
| Combat | Stub gates only (melee/shoot cooldown + visual.play) |
| Power-ups | Buff timers API on player only |
| Character library | Not started |
| Start screen | Not started |
| Student template | Stub guide only |
| Ability gating | Stub present (`force_all_abilities = true`) |

## Recently completed

- `slice-03`: `PlayerController` + `PlayerVisual` + `AbilitySet`, sandbox scene
- `slice-02`: Prefixed `p1_*`…`p4_*` actions + docs
- `slice-01`: Godot 4.3 pixel bootstrap
- `slice-00`: Agent docs + slice workflow

## Blockers

- None

## Playtest notes

- F5 → brown floor, red square; P1 WASD + Space / J / K
- Headless should print InputMap OK then `PlayerSandbox OK: P1 square ready …`
