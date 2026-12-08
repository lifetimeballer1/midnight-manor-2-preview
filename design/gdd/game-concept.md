# Midnight Manor — Game Concept (DRAFT scaffold)

> Status: seeded at studio formation (2026-12-08) from the established
> Midnight Manor game, **not yet an approved GDD**. Confirm or replace this
> through the `@brainstorm` → `@design-review` flow before production.

## One-line concept

A moonlit 3D village/base builder in Godot 4.7/GDScript: raise a manor on a
tile map, gather resources, hire and assign villagers, research, and hold
the walls when raid horns sound.

## Knowns inherited from the existing game

- 3D, Compatibility renderer, Windows desktop + single-threaded web export
  (Safari-safe); phone-first UI constraints.
- Core loop shape: build (ghost preview → confirm, cancel never spends) →
  assign workers → collect/upgrade → defend waves → grow population.
- Starting map in the existing game is 20×16 tiles; confirm for this
  project rather than assuming.
- Source art originates from the user's `Game Assets.blend` (read-only;
  see `AGENTS.md` hard rules in the repo root).

## Open design questions (for @brainstorm)

- Is this project a clean rebuild/port of the existing game, a sequel
  (`Midnight Manor II` exists as a working title elsewhere), or a new
  take? The title above follows the user's "Midnight Manor".
- Design pillars and target session length.
- Scope of the first vertical slice (single tile map + one raid wave?).
- Save-game format versioning from day one (old saves must keep loading).

## Engine

Godot 4.7.2, GDScript, Compatibility renderer, Jolt physics. See
`project.yaml` and `docs/engine-reference/godot/VERSION.md`.
