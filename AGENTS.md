# PixelFX Project Instructions

## General
- Follow `docs/AUTHORING.md` as the authoring contract and `skills/pixelfx/SKILL.md` as the task workflow.
- Prefer existing effects and shared toolkit primitives before creating new source files.
- Keep effects deterministic; use seeded RNG and never `Math.random()` or `Date` in effect logic.
- For BQG-targeted effects, follow `docs/PRODUCTION_PIPELINE.md` end-to-end: Brief → reuse → design lock → draft → render/inspect → three effective refinement rounds → check → final export → package → handoff. Record each review round; a passing automated check is not visual approval.
- Do not commit generated preview records or unrelated output unless requested.

## BQG target profile
When a task explicitly targets BQG Godot:
1. Read `docs/BQG_WORKFLOW.md`, `docs/PRODUCTION_PIPELINE.md`, and `docs/VFX_CONTRACT.md`; follow the linked BQG delivery and scene-integration specifications.
2. Use the exact BQG requirement ID and brief supplied by the task owner; do not infer gameplay rules from an effect name.
3. Deliver transparent PNG sprite sheets plus the actual Aseprite-style JSON metadata. Do not claim to produce Godot `.tscn`/`.tres` files.
4. Distinguish bake-time options from host-side runtime controls. A baked sheet cannot continuously change its internal pixels, particle count, palette, or choreography.
5. Record the actual fps, loop, frame size, columns, and pivot from the generated metadata.
6. Include a manifest conforming to `docs/VFX_CONTRACT.md`, source path/revision, BQG requirement ID, and known limitations.
7. Do not bake the stock PixelFX character into BQG effects unless the requirement explicitly asks for it.
8. Mark the hand-off `PIXELFX_READY` only after render inspection and checks pass. BQG owns Godot integration and final acceptance.

## Shared contract changes
The BQG Contract is mirrored in `guige821/BQGGodot/godot/docs/VFX_CONTRACT.md`. Any contract change must update both copies in one coordinated change, keep them byte-identical, and record the version change.

- BQG-targeted work uses `docs/AGENT_AUTOMATION.md` with `docs/PRODUCTION_PIPELINE.md`: run all deterministic production/check/export/package steps autonomously; the three effective refinement rounds are not three human approval gates. Ask only for missing gameplay semantics, unresolved visual direction, Contract changes, or exhausted retries.
