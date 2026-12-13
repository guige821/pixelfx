# PixelFX Project Instructions

## General
- Follow `docs/AUTHORING.md` as the authoring contract and `skills/pixelfx/SKILL.md` as the task workflow.
- Prefer existing effects and shared toolkit primitives before creating new source files.
- Keep effects deterministic; use seeded RNG and never `Math.random()` or `Date` in effect logic.
- Render, inspect motion, refine at least three rounds, and run `node tools/check.mjs <effect-id>` before delivery.
- Do not commit generated preview records or unrelated output unless requested.

## BQG target profile
When a task explicitly targets BQG Godot:
1. Read `docs/BQG_WORKFLOW.md` and `docs/VFX_CONTRACT.md`.
2. Use the exact BQG requirement ID and brief supplied by the task owner; do not infer gameplay rules from an effect name.
3. Deliver transparent PNG sprite sheets plus the actual Aseprite-style JSON metadata. Do not claim to produce Godot `.tscn`/`.tres` files.
4. Distinguish bake-time options from host-side runtime controls. A baked sheet cannot continuously change its internal pixels, particle count, palette, or choreography.
5. Record the actual fps, loop, frame size, columns, and pivot from the generated metadata.
6. Include a manifest conforming to `docs/VFX_CONTRACT.md`, source path/revision, BQG requirement ID, and known limitations.
7. Do not bake the stock PixelFX character into BQG effects unless the requirement explicitly asks for it.
8. Mark the hand-off `PIXELFX_READY` only after render inspection and checks pass. BQG owns Godot integration and final acceptance.

## Shared contract changes
The BQG Contract is mirrored in `guige821/BQGGodot/godot/docs/VFX_CONTRACT.md`. Any contract change must update both copies in one coordinated change, keep them byte-identical, and record the version change.
