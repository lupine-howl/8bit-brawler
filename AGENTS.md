# AGENTS.md — Start here

This file is the entry point for coding agents working on **8bit-brawler**.

## What this project is

A Godot 4 local multiplayer 8-bit brawler for a school project:

- 4 players (2 keyboard + 2 gamepad)
- Procedural single-screen arenas
- Placeholder square fighters in V1 (student sprites later)
- Character library students can extend in the editor
- Power-ups, melee, shoot, jump — all enabled in V1

## Read order (do this every session)

1. [docs/STATUS.md](docs/STATUS.md) — what is done / next
2. [docs/SLICES.md](docs/SLICES.md) — pick the next open slice
3. [docs/PRODUCT_SPEC.md](docs/PRODUCT_SPEC.md) — scope and requirements
4. [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — systems and folder layout
5. [docs/CONVENTIONS.md](docs/CONVENTIONS.md) — coding rules
6. [docs/DECISIONS.md](docs/DECISIONS.md) — do not silently reverse these

Only read [docs/STUDENT_GUIDE.md](docs/STUDENT_GUIDE.md) when changing the character drop-in workflow.

## How to work

This repo uses **spec-driven vertical slices**, not sprint-based agile.

1. Claim **one** slice from `docs/SLICES.md` (lowest open ID with dependencies met).
2. Implement only that slice’s acceptance criteria.
3. Keep diffs small and on-slice. No drive-by refactors.
4. Update `docs/STATUS.md` and mark the slice done in `docs/SLICES.md`.
5. If you make a lasting technical choice, add an entry to `docs/DECISIONS.md`.
6. Commit with a message that names the slice (`slice-03: procedural arena generator`).

## Hard constraints

- Engine: **Godot 4.x** (GDScript unless a decision says otherwise).
- V1 players are **placeholder squares** with **all abilities unlocked**.
- Ability gating by animation presence is **designed for later**, not enforced in V1.
- Arenas are **one screen** — no scrolling, no splitscreen.
- Palette stays **8-bit retro** (see product spec). Platforms brown/green/white, hazards red, springs pink.
- Do not invent online multiplayer, complex AI, or multi-screen levels.

## Definition of done (every slice)

- Acceptance criteria in the slice are met
- Project still opens / runs for the slice’s test path (document how to verify)
- `docs/STATUS.md` and `docs/SLICES.md` updated
- No unrelated files changed

## When blocked

- Prefer the smallest decision that unblocks the slice; record it in `docs/DECISIONS.md`.
- Do not expand scope into a later slice to “save a future trip.”
- If the product spec and a slice disagree, **slice + STATUS win for sequencing**; update the spec in the same PR if you clarify intent.
