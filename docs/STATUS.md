# Status

**Last updated:** 2026-07-28  
**Current milestone:** M1 — Playable squares on a procedural arena  
**Next slice:** `slice-05` — Procedural one-screen level  
**Active engine project:** Godot 4.3 — main scene `scenes/Battle.tscn`

## Snapshot

| Area | State |
|------|--------|
| Agent docs / workflow | Done (M0) |
| Godot project | Done — 320×180 pixel bootstrap |
| 4-player input | Done — pads + keyboard fallbacks for P3/P4 |
| Placeholder players | Done — 4 colored squares in Battle |
| Procedural arena | Not started (static floor + one platform) |
| Combat | Stub gates only |
| Power-ups | Buff timers API on player only |
| Character library | Not started |
| Start screen | Not started |
| Student template | Stub guide only |
| Ability gating | Stub present (`force_all_abilities = true`) |

## Recently completed

- `slice-04`: `Battle.tscn` with 4 players + static arena; P3/P4 keyboard fallbacks
- `slice-03`: `PlayerController` + `PlayerVisual` + `AbilitySet`, sandbox scene
- `slice-02`: Prefixed `p1_*`…`p4_*` actions + docs
- `slice-01`: Godot 4.3 pixel bootstrap
- `slice-00`: Agent docs + slice workflow

## Blockers

- None

## Playtest notes

- F5 → four squares on brown floor / green platform
- No gamepads? Use P3 TFGH+R/C/V and P4 UIO;+P/[/]
