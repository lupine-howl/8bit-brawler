# 8bit-brawler

Local 4-player 8-bit brawler for a school project: procedural single-screen arenas, placeholder square fighters (student sprites later), character library, and timed power-ups.

**Engine:** Godot **4.3+** (GDScript)

## Run the game

1. Install [Godot 4.3+](https://godotengine.org/download) (standard build, not .NET).
2. Open Godot → **Import** → select this repo’s `project.godot`.
3. Press **F5** (or Play). The main scene is `scenes/StartScreen.tscn` (pick fighters, then brawl).

Pixel settings already in the project:

- Base viewport: **320×180**
- Window override: 1280×720
- Stretch: `viewport` + `keep` + **integer** scale
- Default canvas texture filter: **Nearest**

## Controls (V1 defaults)

| Player | Device | Move | Jump | Melee | Shoot |
|--------|--------|------|------|-------|-------|
| P1 | Keyboard | WASD | Space | J | K |
| P2 | Keyboard | Arrows | Enter | `,` | `.` |
| P3 | Gamepad 0 **or** TFGH | A / **R** | X / **C** | B / **V** |
| P4 | Gamepad 1 **or** UIO; | A / **P** | X / **[** | B / **]** |

Full notes: [docs/INPUT.md](docs/INPUT.md). Bindings are created by autoload `InputMapSetup`.

### Battle arena

F5 loads four colored squares on a **procedural** arena (brown/green/white platforms, red hazards, pink springs).

- Top HUD: stocks + HP pips (`P1 s3 ###`)
- Melee: P1 `J`, P2 `,`, P3 `C`, P4 `[` (or gamepad X)
- Shoot: P1 `K`, P2 `.`, P3 `V`, P4 `]` (or gamepad B)
- Power-ups: **S** speed, **J** jump, **B** bullets (~30s, refresh on re-pickup)
- Ladders: climb with up/down (W / ↑ / T / I); jump to dismount
- Bottom: seed; **F1** new layout; set `Battle.arena_seed` ≥ 0 for a fixed demo
- 0 HP → lose a stock and respawn; 0 stocks → eliminated

## For humans

| Doc | Purpose |
|-----|---------|
| [docs/PRODUCT_SPEC.md](docs/PRODUCT_SPEC.md) | Vision, V1 scope, non-goals |
| [docs/WORKFLOW.md](docs/WORKFLOW.md) | Why slices beat classic agile for agent work |
| [docs/SLICES.md](docs/SLICES.md) | Ordered backlog with acceptance criteria |
| [docs/STATUS.md](docs/STATUS.md) | What’s done / next |
| [docs/STUDENT_GUIDE.md](docs/STUDENT_GUIDE.md) | How students will add characters |
| [docs/INPUT.md](docs/INPUT.md) | 4-player control bindings |

## For coding agents

Start at **[AGENTS.md](AGENTS.md)**. Do not skip `docs/STATUS.md` and `docs/SLICES.md`.

## V1 snapshot

- 4 players: 2× keyboard, 2× gamepad
- Procedural one-screen block arenas (brown/green/white platforms, red hazards, pink springs, slate movers, ochre ladders)
- Square placeholders with full moveset (move, jump, melee, shoot)
- Power-ups: speed, bullets, jump (~30s)
- Character library + start screen selection (scaffold → playable across M3)
- Later: abilities unlock only for animations students actually add

## Workflow choice

This repo uses **spec-driven vertical slices**, not Scrum sprints. See [docs/WORKFLOW.md](docs/WORKFLOW.md).

## Current status

See [docs/STATUS.md](docs/STATUS.md).
