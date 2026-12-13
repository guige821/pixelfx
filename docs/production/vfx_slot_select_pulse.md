# vfx_slot_select_pulse — Production Record

- BQG requirement: P1 / M4 shop cross-screen peg purchase and slot selection
- Effect ID: `vfx_slot_select_pulse`
- Source: `src/fx/ui/slot-select-pulse.js`
- Target engine: Godot 4.7.2 stable
- Contract: 1.0
- Effect version: 0.1.0 (draft)
- Lifecycle: seamless loop, 1.2 s, 30 fps
- Canvas / pivot: 64×64 / [32, 32]
- Intended BQG placement: `board_plane`, attached to the authoritative selected peg-slot transform
- Current status: `DRAFTING` — official package exported; one visual refinement round complete; not `PIXELFX_READY`

## Brief

A crisp four-corner selection frame identifies the currently focused valid peg slot during the pending shop-placement transaction. The frame must remain legible at the standard peg scale, preserve the peg silhouette and neighboring slot readability, and communicate focus without implying that the purchase has already committed.

Visual direction: restrained frost-cyan edge (#22D3EE) with pale-cyan/white corner accents, a single perimeter scan point, quiet breathing intensity, and minimal glow. No particles, text, full-screen wash, or filled center.

Lifecycle: continuous loop while a valid slot is actively focused. BQG owns start/stop and target selection. Stop on confirm, cancel, rejection, transaction reset, or target destruction.

Runtime/bake boundary:
- Bake-time: palette and all internal frame motion/shape.
- Host-controlled: world transform/slot attachment, visibility, opacity/modulate, playback speed, start/stop.
- Not supported: dynamic changes to the internal scan path or geometry without a new export.

## Reuse review

Catalog descriptions were searched for target frames, highlights, selection markers, reticles and shop UI. No directly reusable loop matching a sparse four-corner peg-slot reticle was identified. This is a provisional `CREATE_NEW` decision; visual comparison against rendered candidates is still pending and must be completed before the reuse gate is closed.

## Design lock

- Pure time-derived loop; no simulated particles or unseeded randomness.
- 64×64 transparent frame with a centered pivot.
- Four open corner brackets; fine partial rails; one traveling perimeter point; small midpoint ticks.
- Center remains transparent to avoid covering the peg.
- 30 fps × 1.2 s = 36 frames; 6 columns in the standard PixelFX sheet layout.
- Palette remains a bake-time option; no false runtime color/particle controls.

## Implementation

Initial pure effect authored in `src/fx/ui/slot-select-pulse.js`. The effect uses the existing PixelFX painter and math/easing utilities. Three source revisions exist: initial implementation, cleanup pass removing unused option/import state, and one evidence-backed visual refinement to make the perimeter scan path continuous at all four corners.

## Required visual refinement evidence

One of the required three visual iterations is complete:
1. **Motion / scan continuity (complete).** Before: official render from workflow run [49149492474](https://github.com/guige821/pixelfx/actions/runs/49149492474), artifact `16690798365`. Review found the scan point jumped at the four corners because each segment stopped short of the next segment's start. Change: use a closed rectangular path spanning [-22,22] × [-18,18], so adjacent segments meet exactly. After: official render from workflow run [49149624902](https://github.com/guige821/pixelfx/actions/runs/49149624902), artifact `16691043061`. The contact sheet was inspected; corner transitions are now continuous and the first/last loop pose matches.
2. **Silhouette / frame geometry review (pending).** Check bracket thickness, rail length and legibility against the actual peg size in Godot.
3. **Target-scale pixel clarity / glow / transparency review (pending).** Review at final in-game scale and confirm the center remains unobstructed.

The first official render and the post-refinement render both passed the effect-specific check and produced the official PNG/JSON/contact sheet/GIF/manifest package. The final artifact is listed below. The three-round gate remains open until rounds 2 and 3 are completed.

Each entry must include observed issue, code change, before/after render evidence and result. Source-only edits do not count as visual refinement.

## Validation and export

- PixelFX `node tools/check.mjs ui/slot-select-pulse`: PASSED in export workflow run [49149769683](https://github.com/guige821/pixelfx/actions/runs/49149769683).
- Official PixelFX `node tools/render.mjs ui/slot-select-pulse --sheet --gif --out artifacts`: PASSED.
- Official package artifact: `pixelfx-render-8`, artifact ID `16691570657`, run [49149769683](https://github.com/guige821/pixelfx/actions/runs/49149769683). Contains `slot-select-pulse.png`, `slot-select-pulse.json`, `contact.png`, `anim.gif` and `manifest.json`; manifest records 36 frames, 64×64 frame size, 30 fps, loop=true, 6 columns and pivot [32,32].
- Visual contact sheet and transparent sprite sheet: inspected. The first refinement improved scan continuity; two required visual review rounds remain.
- Global repository-wide `pixelfx-check`: the latest full check was cancelled by a subsequent branch update; the effect-specific check in the export workflow passed. A fresh full check is still required.
- Godot import and real M4 acceptance: BLOCKED.

Do not mark `PIXELFX_READY` until the three visual refinement rounds, official check, official PNG/JSON export and package consistency checks pass. Do not mark BQG `ACCEPTED` until the real Godot M4 shop transaction is connected and verified in the cabinet scene.
