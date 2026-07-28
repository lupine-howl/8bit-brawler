# 8bit-brawler

Local 4-player 8-bit brawler for a school project: procedural arenas, placeholder square fighters, character library (see `characters/_template/` + `docs/STUDENT_GUIDE.md`), and timed power-ups.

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

### Start → Battle

1. Press any action to **join**, Left/Right to pick, Jump to **ready**. The first ready starts a **20s** timer (or start early when all 4 are ready). Avatars are unique; anyone not ready sits out. In battle, sit-outs can press **Jump** to late-join.
2. Battle spawns only ready players (spread around the arena).
   - Top: compact HP bars + stock pips
   - Wrap left/right · fall off bottom = lose a stock
   - Green-top / brown-under platforms · short pink springboards
   - **F1** new arena · **Esc** back to start
3. Add fighters: [docs/STUDENT_GUIDE.md](docs/STUDENT_GUIDE.md)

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
- Procedural **3×3-screen** arenas (follow-cam, retro BG variety, black borders, chaser enemies, mountains/ladders, hazards, springs, movers)
- Square placeholders with full moveset (move, jump, melee, shoot)
- Power-ups: speed, bullets, jump (~30s)
- Character library + start screen selection (scaffold → playable across M3)
- Later: abilities unlock only for animations students actually add

## Workflow choice

This repo uses **spec-driven vertical slices**, not Scrum sprints. See [docs/WORKFLOW.md](docs/WORKFLOW.md).

## Current status

See [docs/STATUS.md](docs/STATUS.md).
