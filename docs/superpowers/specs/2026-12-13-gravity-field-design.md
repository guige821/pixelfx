# Gravity Field Effect Design

## Goal

Add a reusable Pixelfx effect that communicates a persistent gravitational field acting on objects inside a circular area. The effect is intended to be exported as a sprite sheet and used in a Godot project; it does not implement gameplay physics.

## Approved direction

Use the selected visual direction A: particles and small debris travel along curved, orbiting paths that gradually spiral inward toward a distinct center. A visible circular boundary communicates the field's radius. Keep it separate from the existing black-hole effect: this should read as a localized field on a game surface, not a large black hole with an accretion disk.

Assume a continuous looping effect, viewed from above, with a dark violet and cool blue palette. These are visual defaults, not gameplay parameters.

## Implementation shape

- Add a pure, deterministic looping effect at `src/fx/shadow/gravity-field.js`, following the existing effect contract and drawing patterns in `src/fx/water/whirlpool.js` and `src/fx/shadow/black-hole.js` without copying their art wholesale.
- Center the circular field on the local origin so the exported pivot corresponds to its gameplay center.
- Show the radius with a restrained, readable circular rim or segmented boundary. Use curved streaks and a small number of brighter motes/debris moving around the center while their radius decreases. Keep the core visually distinct but not so large that the effect reads as an explosion.
- Use a compact, near-square canvas sized for the complete field and its glow; expose a palette and deterministic seed through standard Pixelfx options.
- Add the effect to the shadow category metadata/catalog as required by the repository's existing conventions.
- Export for Godot using the existing sprite-sheet tool (`node tools/render.mjs shadow/gravity-field --sheet`). The sheet remains transparent and the generated JSON provides frame timing and pivot data.

## Behavior and constraints

- Loop seamlessly at the declared duration and frame rate.
- Produce identical frames for identical time and seed; do not use unseeded randomness.
- Keep all visible field activity inside the circular influence radius, allowing only soft glow to approach the canvas edge.
- Preserve legibility at native pixel scale: clear circular range, unmistakable inward motion, limited noisy speckles, and a visible central attractor.
- Do not change the behavior or appearance contract of other effects; do not add actual forces, physics nodes, or Godot-specific runtime code to Pixelfx.

## Validation

1. Render the effect as a contact sheet, full-frame preview, and transparent sprite sheet.
2. Inspect the animation at native scale and confirm the inward spiral and circular range are immediately readable.
3. Run `node tools/check.mjs shadow/gravity-field` and address loop seams, out-of-bounds drawing, nondeterminism, and performance failures.
4. Confirm the emitted sheet metadata has the expected loop, frame size, frame rate, and center pivot, suitable for Godot import.
