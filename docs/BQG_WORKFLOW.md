# BQG Delivery Workflow — PixelFX Authoring Side

This file is the PixelFX-side execution instruction for producing effects for `guige821/BQGGodot`. The shared hand-off contract is [VFX_CONTRACT.md](VFX_CONTRACT.md). Read it before preparing a BQG delivery.

## 1. Role

PixelFX is the authoring and export source. Produce pixel-art effects as code in `src/fx/<category>/<name>.js`, reuse the existing PixelFX toolkit, and export engine-neutral sprite sheets plus metadata.

Do not generate or edit BQG gameplay code, Godot scenes, Godot resources, physics, score logic, or game event timing. Do not assume that a PNG export is already integrated into BQG.

## 2. Start from the BQG requirement

Before authoring:

1. Read the exact BQG requirement supplied for this task, including its requirement ID and acceptance criteria.
2. Confirm trigger meaning, target object, visual intent, approximate display size, placement space, expected duration/looping, palette constraints, and whether the effect needs independently controllable layers.
3. Identify which values must be baked into the sprite sheet and which host-side presentation controls BQG can handle after import.
4. If gameplay semantics or required visual inputs are unclear, report the gap. Do not invent gameplay rules.

The BQG source of truth is `godot/docs/VFX_ASSET_DEVELOPMENT_LIST.md` and its linked visual/rendering/physics specifications. Use the exact requirement excerpt supplied by the BQG task owner; do not silently replace it with an effect-name guess.

## 3. Reuse before creating

Use `node tools/list.mjs <words>` and `docs/CATALOG.md` to find candidates. Render the closest candidates and inspect their contact sheets. Prefer reusing an existing effect with a palette/seed/angle/flip or supported option change over creating a duplicate.

For new work, follow `docs/AUTHORING.md` and the repository skill workflow:

1. State the visual direction in one sentence.
2. Read two or three relevant source effects and the applicable toolkit code.
3. Draft; when direction is open, create 3–5 genuinely different alternatives.
4. Render and inspect contact sheets and full motion.
5. Fix the worst visual issue and repeat for at least three review rounds.
6. Run `node tools/check.mjs <effect-id>` and fix all failures.
7. Remove rejected drafts from the final delivery.

Use seeded randomness only. Preserve PixelFX local-coordinate and pivot conventions. Keep one-shots empty at their end and loops seamless.

## 4. Design for BQG's delivery reality

The standard Godot hand-off is a baked transparent PNG sprite sheet plus Aseprite-style JSON. PixelFX's color and light buffers are composited during export; do not promise BQG separate live color/light channels from the baseline sprite-sheet output.

Treat authoring options as bake-time controls unless a capability is explicitly implemented by BQG after import. In particular:

- Palette, seed, particle count, shape, and internal choreography are bake-time unless exported as separate variants/layers.
- BQG may control host-side transform, tint/modulate, opacity, playback speed, visibility, placement, and lifecycle only where its adapter supports them.
- If a gameplay value must change the internal visual structure continuously, flag it as a BQG-native runtime-effect requirement instead of faking a live parameter.
- Split layers only when BQG needs independent timing, tint, visibility, placement, or lifecycle. Keep inseparable effects in one sheet.

Avoid character/actor content from PixelFX's stock dummy unless the BQG requirement explicitly calls for a character sprite. BQG's primary presentation is a 3D pachinko cabinet and board; effects should normally be designed as local pixel effects without a baked stock actor.

## 5. Export

For each selected effect, export:

```bash
node tools/render.mjs <category>/<name> --sheet
```

Use the actual output PNG and JSON produced by the tool. Preserve transparent background. Record the real fps, loop, frame dimensions, columns, and pivot from `meta.pixelfx`; do not hand-author values that disagree with the export.

Do not commit generated preview records, GIFs, MP4s, or unrelated build output as part of the delivery unless the task explicitly requests them.

## 6. Delivery package

Use a stable ID such as `vfx_peg_hit` for the BQG-facing identity. Preserve the PixelFX source path separately.

Recommended package:

```text
<effect_id>/
  <effect-name>.png
  <effect-name>.json
  manifest.json
  README.md
```

Only include files that exist and are needed. The manifest must conform to [VFX_CONTRACT.md](VFX_CONTRACT.md).

README must state:
- BQG requirement ID(s).
- PixelFX source path and source revision.
- Effect ID and effect version.
- Export filenames.
- Actual fps, loop, frame size, columns, and pivot.
- Placement space and intended display scale.
- Bake-time options/variants.
- Runtime controls that are genuinely supported after import.
- Known limitations and visual review notes.

## 7. Handoff gate

Mark an item ready for BQG integration only when:

- The source effect is committed.
- The exported PNG and JSON are present.
- The manifest matches the actual export.
- PixelFX checks pass.
- Contact sheet and motion have been inspected.
- Required BQG requirement IDs are recorded.
- No unsupported runtime capability is claimed.

Use the status `PIXELFX_READY`; this means export-ready, not accepted in the BQG game. BQG owns integration and in-game acceptance.

## 8. Change discipline

If a BQG request appears to require a new Contract field or a runtime capability not covered by the current contract, propose the smallest necessary change. Do not unilaterally redefine the shared contract. Update both repository copies in the same coordinated change and increment the contract version when required.
