# BQG Delivery Workflow — PixelFX Authoring Side

This file is the PixelFX-side execution instruction for producing effects for `guige821/BQGGodot`. The shared hand-off contract is [VFX_CONTRACT.md](VFX_CONTRACT.md). Detailed production gates and review records are defined in [PRODUCTION_PIPELINE.md](PRODUCTION_PIPELINE.md).

The BQG-side receiving and integration standards are:
- [VFX_ASSET_DELIVERY_SPEC.md](https://github.com/guige821/BQGGodot/blob/docs/pixelfx-vfx-integration/godot/docs/VFX_ASSET_DELIVERY_SPEC.md)
- [VFX_SCENE_INTEGRATION_SPEC.md](https://github.com/guige821/BQGGodot/blob/docs/pixelfx-vfx-integration/godot/docs/VFX_SCENE_INTEGRATION_SPEC.md)
- [PIXELFX_INTEGRATION_WORKFLOW.md](https://github.com/guige821/BQGGodot/blob/docs/pixelfx-vfx-integration/godot/docs/PIXELFX_INTEGRATION_WORKFLOW.md)

## 1. Role and boundary

PixelFX owns effect source authoring, visual iteration, automated source checks, and export of transparent PNG sprite sheets plus Aseprite-style JSON metadata. BQG owns gameplay semantics, Godot import/runtime adaptation, anchors, game-time scheduling, pooling, scene construction, and in-game acceptance.

Do not generate or edit BQG gameplay code, Godot scenes/resources, physics, score logic, or game event timing. An exported PNG is not yet integrated into BQG. PixelFX handoff ends at `PIXELFX_READY`; BQG alone can declare integration and game acceptance states.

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
10. **Ready gate** — mark `PIXELFX_READY` only when the production pipeline and BQG delivery package checklist pass. BQG separately owns Godot integration and `ACCEPTED`.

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

Recommended package (use the stable effect_id as every file's basename):

```text
<effect_id>/
  <effect_id>.png
  <effect_id>.json
  <effect_id>.manifest.json
  README.md
  production-record.md
```

The manifest must conform to [VFX_CONTRACT.md](VFX_CONTRACT.md) and the BQG [delivery specification](https://github.com/guige821/BQGGodot/blob/docs/pixelfx-vfx-integration/godot/docs/VFX_ASSET_DELIVERY_SPEC.md). The production record must preserve the Brief, reuse decision, three effective refinement rounds, automated Check output, preview evidence, source path/commit, and final export facts. Do not include rejected drafts or unrelated preview output unless requested.

BQG receives the package and creates Godot Resources, `.tres`, `.tscn`, and runtime integration on its own side. Do not add engine-specific files to the PixelFX package.

## 5. Shared contract changes

If a requirement needs a field or runtime capability not covered by the current Contract, propose the smallest necessary change. Do not redefine the Contract unilaterally. Update both repository copies in a coordinated change and increment the version when required.


## 6. Branch and merge policy

Run the entire PixelFX production pipeline on a dedicated branch per effect, normally `vfx/<effect_id>`, created from the latest `main`. Do not author or iterate BQG-targeted effects directly on `main`.

The branch is the production workspace: keep source edits, drafts needed for iteration, renders/previews, refinement evidence, checks, final export, and package validation there. Open a delivery PR only after `PIXELFX_READY`.

The delivery PR should contain only the effect's maintainable source, final PNG/JSON/manifest/README/production record, and strictly necessary catalog/index updates. Exclude rejected drafts, temporary renders, unrelated refactors, workflow/tooling changes, and general documentation changes. Split those into separate PRs. Review the changed-file list against the effect ID before merge. BQG Godot integration remains a separate BQG-side branch and PR; PixelFX does not merge Godot scenes or runtime code.
