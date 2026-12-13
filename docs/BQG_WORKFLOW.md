# BQG Delivery Workflow — PixelFX Authoring Side

This file is the PixelFX-side execution instruction for producing effects for `guige821/BQGGodot`. The shared hand-off contract is [VFX_CONTRACT.md](VFX_CONTRACT.md). Detailed production gates and review records are defined in [PRODUCTION_PIPELINE.md](PRODUCTION_PIPELINE.md).

## 1. Role and boundary

PixelFX owns effect source authoring, visual iteration, automated source checks, and export of transparent PNG sprite sheets plus Aseprite-style JSON metadata. BQG owns gameplay semantics, Godot import/runtime adaptation, anchors, game-time scheduling, pooling, and in-game acceptance.

Do not generate or edit BQG gameplay code, Godot scenes/resources, physics, score logic, or game event timing. An exported PNG is not yet integrated into BQG.

## 2. Required production sequence

Every BQG-targeted effect follows `docs/PRODUCTION_PIPELINE.md`:

1. **Brief** — bind work to exact BQG requirement IDs; confirm trigger, target, visual intent, target display size, placement, lifecycle, dynamic inputs, layer needs, and acceptance criteria. Do not invent missing gameplay semantics.
2. **Reuse search** — search `node tools/list.mjs <words>` and `docs/CATALOG.md`; render and inspect candidates. Record reuse/modify/bake-options/create decision.
3. **Design lock** — choose pure or simulated implementation, local canvas/origin, duration/fps/loop, choreography, palette, and necessary variants/layers.
4. **Draft** — follow `docs/AUTHORING.md`; if direction is open, create 3–5 materially different options. Otherwise one focused draft is sufficient.
5. **Render & inspect** — review contact sheet, full motion, target-size readability, pivot, transparency, and ending/loop.
6. **Refine** — at least three effective review rounds. Each round records a concrete issue, code change, fresh render, and observed result. Re-rendering or changing seed alone does not count.
7. **Automated check** — run `node tools/check.mjs <effect-id>`; fix all FAILs and review every warning. A passing exit code does not replace visual review.
8. **Final export** — run `node tools/render.mjs <effect-id> --sheet`; verify PNG and JSON against source metadata.
9. **Package & handoff** — include manifest, README, requirement IDs, source revision, effect/contract versions, export facts, bake-time options, supported runtime controls, and known limitations.
10. **Ready gate** — mark `PIXELFX_READY` only when the production pipeline checklist passes. BQG separately owns `BQG_ACCEPTED`.

## 3. BQG-specific asset constraints

The standard Godot hand-off is a baked transparent PNG sprite sheet plus Aseprite-style JSON. PixelFX's color and light buffers are composited during export; do not promise separate live color/light channels from the baseline output.

- Palette, seed, particle count, shape, and internal choreography are bake-time unless delivered as separate variants/layers.
- BQG may control host-side transform, tint/modulate, opacity, playback speed, visibility, placement, and lifecycle only where its adapter supports them.
- If a gameplay value must continuously alter internal visual structure, flag a BQG-native runtime-effect requirement instead of faking a live parameter.
- Split layers only when BQG needs independent timing, tint, visibility, placement, or lifecycle.
- Avoid the PixelFX stock character unless BQG explicitly requires it; BQG effects normally target the 3D pachinko cabinet/board.

## 4. Export and package

Export with:

```bash
node tools/render.mjs <category>/<name> --sheet
```

Verify transparent PNG, frame layout, JSON validity, fps, loop, frame size, columns, and pivot. Pivot is the authored origin, not automatically the image center.

Recommended package:

```text
<effect_id>/
  <effect-name>.png
  <effect-name>.json
  manifest.json
  README.md
```

The manifest must conform to [VFX_CONTRACT.md](VFX_CONTRACT.md). Do not include rejected drafts or unrelated preview output unless requested.

## 5. Shared contract changes

If a requirement needs a field or runtime capability not covered by the current Contract, propose the smallest necessary change. Do not redefine the Contract unilaterally. Update both repository copies in a coordinated change and increment the version when required.
