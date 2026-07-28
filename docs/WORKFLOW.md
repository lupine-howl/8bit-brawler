# Workflow: agents + humans (not classic agile)

## Short answer

**Prefer spec-driven vertical slices over Scrum-style agile.**  
Keep the useful agile habits (small increments, working software, inspect/adapt). Drop the ceremony that assumes human sprint teams.

## Why not classic agile here

| Agile habit | Fit for agents | Notes |
|-------------|----------------|-------|
| Timeboxed sprints | Poor | Agents don’t calendar-plan; slices finish when criteria pass |
| Story points / velocity | Poor | No stable “team velocity”; size by dependency + risk instead |
| Vague user stories | Poor | Agents need explicit acceptance criteria and file targets |
| Daily standups | N/A | Replace with living `STATUS.md` |
| Backlog grooming meetings | Partial | Humans groom **slices**; agents execute the next open one |
| Working increment each cycle | Excellent | Keep this — each slice should be demoable |
| Definition of Done | Excellent | Encode in `AGENTS.md` + each slice |

Classic agile optimizes for **coordination among people**. Agent work optimizes for **unambiguous specs, small blast radius, and resumable state**.

## Recommended setup: Spec-driven slices

```
PRODUCT_SPEC  →  ARCHITECTURE  →  ordered SLICES  →  STATUS
                     ↑                    │
                     └──── DECISIONS ←────┘
```

1. **Product spec** — stable goals, V1 scope, explicit non-goals.
2. **Architecture** — folders, systems, ownership boundaries.
3. **Slices** — ordered, dependency-aware increments with acceptance criteria.
4. **Status** — single source of “what’s true now.”
5. **Decisions** — short ADRs so agents don’t thrash.

### Slice rules

- One vertical outcome (e.g. “4 squares move on a generated arena”), not a horizontal layer (“all UI”).
- Dependencies listed (`needs: slice-02`).
- Acceptance criteria are binary and testable.
- Estimate difficulty as: **touch surface** (files/systems) + **risk** (physics, input, procedural), not days/weeks.
- Only one slice in progress per agent branch unless a human says otherwise.

### Human role

- Prioritize / rewrite slices
- Playtest and reject slices that “pass criteria” but feel wrong
- Record product decisions
- Keep student-facing docs accurate

### Agent role

- Read `AGENTS.md` first
- Implement the next open slice
- Update STATUS / SLICES / DECISIONS
- Open or update a PR per branch of work

## Optional light agile flavor

If the class already uses agile language, map it like this:

| Say this in class | Use this in the repo |
|-------------------|----------------------|
| Epic | Product theme in `PRODUCT_SPEC.md` |
| Story | One slice in `SLICES.md` |
| Sprint | A **milestone** (group of slices), not a calendar box |
| DoD | Slice acceptance criteria + `AGENTS.md` DoD |
| Retro | Edit conventions/decisions after a playtest |

Milestones for this project:

- **M0** — Docs & repo contract (this PR)
- **M1** — Playable 4-player squares on a procedural arena
- **M2** — Combat + power-ups
- **M3** — Character library + start screen select
- **M4** — Student template + ability-gating stub

## Anti-patterns

- Giant “implement the game” agent prompts with no slice ID
- Parallel agents editing the same systems without slice ownership
- Hidden decisions only in chat (always write to `DECISIONS.md`)
- Rewriting architecture mid-slice without updating docs in the same change
- Enforcing post-V1 animation gating during V1 “because it’s cool”

## Prompt template for the next agent

```
Read AGENTS.md, then docs/STATUS.md and docs/SLICES.md.
Implement the next open slice only.
Follow docs/CONVENTIONS.md.
Update STATUS and SLICES when done.
Open/update the PR for this branch.
```
