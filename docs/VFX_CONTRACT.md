# BQG × PixelFX VFX Contract v1.0

- Contract ID: `bqg.pixelfx.vfx`
- Version: `1.0.0`
- Status: initial integration contract
- Canonical copies: `pixelfx/docs/VFX_CONTRACT.md` and `BQGGodot/godot/docs/VFX_CONTRACT.md`

## 1. Purpose and authority

This contract is the shared boundary between PixelFX authoring/export and BQG Godot runtime integration.

- PixelFX owns the authored effect code, visual design, baked frame output, and export metadata.
- BQG owns gameplay events, runtime placement, parameter-to-game-state mapping, scheduling, pooling, and in-game acceptance.
- The contract describes the hand-off. It does not require PixelFX to generate Godot scenes or scripts.
- The two repository copies must remain text-identical for a given contract version. A change to either copy must update the other in the same coordinated change. The version and change note must be updated when the contract changes.

## 2. Delivery model and current PixelFX capability

For Godot delivery, the supported baseline is:

- Transparent PNG sprite sheet, frames arranged in a grid.
- Aseprite-style JSON metadata, including frame rectangles/durations and `meta.pixelfx` metadata such as fps, loop, columns, frame size, and pivot.
- The effect's visual output is baked into the exported frames. PixelFX's color and light buffers are composited for sprite-sheet export; glow is therefore not a separately addressable runtime light channel in the baseline export.
- PixelFX authoring options are applied when rendering/exporting. They do not automatically become live Godot parameters after export.

Do not claim that a baked sprite sheet can change its internal particle count, palette, shape, or choreography at runtime unless separate variants/layers or a future live runtime adapter explicitly provide that capability.

## 3. Minimum manifest

Each delivered effect must include a small manifest alongside the exported PNG and JSON. Use JSON and only include optional sections when needed.

```json
{
  "contract": "bqg.pixelfx.vfx",
  "contract_version": "1.0.0",
  "effect_id": "vfx_peg_hit",
  "version": "1.0.0",
  "source": {
    "repository": "guige821/pixelfx",
    "path": "src/fx/impacts/peg-hit.js"
  },
  "export": {
    "image": "peg-hit.png",
    "metadata": "peg-hit.json",
    "format": "spritesheet",
    "fps": 30,
    "loop": false,
    "pivot": [48, 56],
    "frame_size": [96, 72],
    "columns": 6
  },
  "parameters": {
    "bake": {
      "palette": {
        "type": "color_ramp",
        "default": ["#382044", "#a64f91", "#f5b9dc", "#ffffff"],
        "description": "Palette used when rendering this exported variant."
      }
    }
  },
  "placement": {
    "space": "local_2d",
    "default_layer": "world"
  },
  "lifecycle": {
    "mode": "one_shot",
    "duration": 0.8
  },
  "dependencies": [],
  "notes": []
}
```

The example is illustrative, not a requirement to use those exact values. The export values must match the actual generated JSON and image.

Required top-level fields: `contract`, `contract_version`, `effect_id`, `version`, `export`.

Required export fields: `image`, `metadata`, `format`. For a sprite sheet, also record actual `fps`, `loop`, `pivot`, `frame_size`, and `columns` when present in PixelFX metadata.

## 4. Parameter rules

Parameters are separated by when they take effect:

- `bake`: applied by PixelFX before export. Changing one requires a new export/variant.
- `runtime`: can be changed by BQG after import without re-rendering, but only when the exported asset and BQG adapter genuinely support it.
- `binding`: optional anchor/target mapping for BQG placement.
- `timing`: optional runtime playback controls when the asset supports them.
- `composition`: optional child-effect arrangement for BQG-side composition.

Do not add empty sections. Do not expose a parameter merely because PixelFX's source code has an option. Every declared parameter needs a stable meaning, type, default where applicable, legal range where applicable, and a statement of whether it is bake-time or runtime.

Runtime parameters supported by a plain imported sprite sheet are intentionally limited to host-side presentation controls such as transform, tint/modulate, opacity, playback speed, and visibility, subject to the BQG adapter. They do not rewrite baked pixels.

For a visual input that must change the internal effect (for example charge amount, hit strength changing spark geometry, rarity palette, or direction-specific choreography), choose one of:
1. export discrete named variants;
2. export independent visual layers that BQG can combine;
3. author a BQG-native runtime effect when continuous live control is essential.

Do not pretend a baked animation is continuously parameterized.

## 5. Placement and coordinate contract

- PixelFX authoring coordinates are local pixel coordinates, with the declared pivot/origin as the local anchor.
- The exported metadata pivot is authoritative. BQG must not infer the pivot from the image center.
- Declare `placement.space` as one of `local_2d`, `screen_ui`, or `board_plane`.
- BQG owns conversion from its gameplay coordinates and 3D anchors into the chosen presentation space.
- For a 3D board-plane effect, BQG owns the billboard/quad orientation, world scale, depth ordering, and pixel-render-pipeline integration.
- Do not bake BQG scene node paths into PixelFX assets.

## 6. Layering and composition

Use one exported sheet for a visually inseparable effect.

Split an effect into separately exported layers only when BQG must independently control at least one of: visibility, tint, timing, placement, or lifecycle. Every layer gets its own stable `effect_id` or child ID and its own export metadata.

Use optional `composition` only when a parent effect coordinates multiple child effects. Keep simple effects flat.

## 7. Lifecycle and timing

Supported lifecycle modes:

- `one_shot`: plays once and completes.
- `loop`: repeats until stopped.
- `sequence`: BQG coordinates multiple child effects or phases.

The exported metadata's fps and loop values are the source for default playback. If the BQG runtime overrides speed, it must preserve intended duration semantics and must use BQG's project time domain where gameplay time scaling applies.

A sprite sheet does not itself implement BQG event scheduling, hit-stop, cancellation, pooling, or anchor tracking. Those are BQG runtime responsibilities.

## 8. Versioning and compatibility

Use SemVer for each effect:

- MAJOR: incompatible manifest, frame layout, pivot, or parameter semantics.
- MINOR: compatible new variant, optional layer, or optional parameter.
- PATCH: visual correction or export fix without changing the integration contract.

Record the PixelFX source revision or commit in delivery notes. Keep `contract_version` separate from effect `version`.

## 9. Validation

Before hand-off, verify:

- PNG and JSON both exist and open.
- JSON frame rectangles match the PNG layout.
- Pivot, fps, loop, frame size, and columns match the actual export.
- Transparent background and nearest-neighbour import are preserved.
- One-shots end cleanly; loops tile without a visible seam.
- The effect fits its canvas and reads at intended display scale.
- `node tools/check.mjs <effect-id>` passes in the PixelFX repository.
- The manifest lists all delivered files and only real parameters/capabilities.

BQG additionally verifies:

- Contract version and manifest validity.
- Imported texture uses nearest filtering and no lossy compression.
- Pivot and scale are correct at the intended anchor.
- Animation speed follows the required gameplay time domain.
- Spawn, completion, cancellation, repeated playback, and pooling behave correctly.
- The effect is visually acceptable in the real BQG scene and does not affect physics, score, PRNG, or gameplay state.

## 10. Change control

Any change to required fields, parameter semantics, coordinate conventions, export format, or lifecycle meanings requires a contract version decision and synchronized updates to both repository copies.

A repository-specific workflow may add stricter rules but must not silently redefine this shared contract.
