# Gravity Field Effect Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a deterministic, seamless looping Pixelfx effect that clearly depicts a circular gravity field pulling orbiting debris into its center, ready for Godot sprite-sheet export.

**Architecture:** Implement one pure effect module under `src/fx/shadow/`, using the established painter, seeded `cycle()` helper, and palette helpers. Run the existing index generator so the generated effect registry, README summary, and catalog stay consistent; validate with the effect checker and renderer rather than adding a second test harness.

**Tech Stack:** JavaScript ES modules, Pixelfx painter/core helpers, Node.js CLI tools, Godot-compatible PNG sprite sheet plus Aseprite-style JSON.

---

## File map

- Create `src/fx/shadow/gravity-field.js`: effect metadata and the pure frame renderer. No physics or Godot runtime code belongs in Pixelfx.
- Regenerate `src/fx/index.js`, `docs/CATALOG.md`, and `README.md` by running `node tools/index.mjs`; do not hand-edit these generated files.
- Generated preview/export files go under `records/shadow/gravity-field/` and are local validation artifacts, not source changes to commit.

## Task 1: Confirm the effect is not present and establish validation commands

**Files:** None.

- [ ] **Step 1: Run the targeted checker before implementation**

Run: `node tools/check.mjs shadow/gravity-field`
Expected: output says no effect matches (the CLI may exit successfully because it resolved no IDs); this confirms the new ID is not already implemented.

- [ ] **Step 2: Check renderer command usage**

Run: `node tools/render.mjs`
Expected: usage text documents `<id|category|pattern>` and `--sheet`; this is the renderer used after implementation.

## Task 2: Create the looping gravity-field effect

**Files:**
- Create: `src/fx/shadow/gravity-field.js`

- [ ] **Step 1: Add metadata and imports following local pure-effect conventions**

Start the module with the following imports and metadata; the field is centered at local origin, circular, looping, and uses the project's standard configurable palette and seed:

```js
import { cycle, fit, clamp, smooth, TAU, WHITE } from "../../core/index.js";
import { VOID } from "./_lib.js";

export const meta = {
  name: "Gravity field",
  desc: "A circular field bends light and draws motes into a glowing core along tight, orbiting spiral paths.",
  tags: ["shadow", "gravity", "field", "vortex", "pull", "loop"],
  size: [144, 144],
  origin: [72, 72],
  duration: 3.2,
  loop: true,
  fps: 30,
  bg: "dark",
  options: { palette: VOID, seed: 8 },
};
```

- [ ] **Step 2: Implement the pure frame drawing function**

Add the following deterministic renderer after the metadata. It builds a segmented range rim, rotating spiral streaks, seeded inward-swirling motes, and a small dark core. Keep the included constants and drawing within the effect's circular footprint:

```js
const D = meta.duration;
const R = 58;
const CORE = 8;

function point(radius, angle) {
  return [Math.cos(angle) * radius, Math.sin(angle) * radius];
}

function moteAt(age, life, startRadius, startAngle, direction, turns) {
  const u = clamp(age / life);
  const q = u * u * (3 - 2 * u);
  const radius = CORE + 2 + (startRadius - CORE - 2) * (1 - q);
  const angle = startAngle + direction * TAU * turns * q;
  return [...point(radius, angle), radius];
}

export function draw(p, t, o) {
  const C = fit(o.palette, 8);
  const phase = t / D;
  const spin = phase * TAU;

  p.glow(0, 0, R * 0.82, C[3], 0.12);

  for (let i = 0; i < 8; i++) {
    const start = (i * TAU) / 8 + spin;
    p.arc(0, 0, R, 1, start, start + TAU / 24, C[5], 0.5 + 0.25 * Math.sin(spin + i));
  }
  for (let i = 0; i < 4; i++) {
    const start = (i * TAU) / 4 - spin * 0.5;
    p.arc(0, 0, R * 0.68, 0.7, start, start + TAU / 10, C[3], 0.3);
  }

  for (let arm = 0; arm < 3; arm++) {
    let previous = null;
    for (let radius = CORE + 4; radius <= R - 3; radius += 1) {
      const angle = (arm * TAU) / 3 + 2.6 * Math.log(radius / CORE) - spin;
      const [x, y] = point(radius, angle);
      if (previous) {
        const pulse = 0.22 + 0.48 * (0.5 + 0.5 * Math.cos(radius * 0.24 - spin * 2 + arm));
        p.line(previous[0], previous[1], x, y, pulse > 0.55 ? C[5] : C[4], pulse);
      }
      previous = [x, y];
    }
  }

  cycle(t, D, 18, o.seed, (rng) => rng.range(1.1, 1.8), (age, life, rng) => {
    const startRadius = rng.range(24, R - 5);
    const startAngle = rng.range(0, TAU);
    const direction = rng.sign();
    const turns = rng.range(0.7, 1.15);
    const [x, y, radius] = moteAt(age, life, startRadius, startAngle, direction, turns);
    const [tailX, tailY] = moteAt(age - 0.07, life, startRadius, startAngle, direction, turns);
    const u = clamp(age / life);
    const alpha = Math.min(1, age * 5) * (1 - smooth(0.72, 1, u));
    if (alpha <= 0) return;
    const color = u > 0.68 ? WHITE : C[6];
    p.line(tailX, tailY, x, y, color, alpha);
    if (radius < CORE + 12) p.glow(x, y, 3, C[6], 0.2 * alpha);
  });

  p.circle(0, 0, CORE + 1, C[5], 0.65);
  p.circle(0, 0, CORE - 1, C[0]);
  p.arc(0, 0, CORE, 1, -Math.PI * 0.85, Math.PI * 0.18, C[7], 0.85);
  p.px(-1, -1, WHITE);
  p.glow(0, 0, CORE * 2.5, C[5], 0.42);
}
```

The full-turn terms make the static geometry and its animation periodic over `D`; `cycle()` provides stable seeded particle variation. Do not add a `create()` state machine to this continuous field.

- [ ] **Step 3: Run the checker and correct any contract failures**

Run: `node tools/check.mjs shadow/gravity-field`
Expected: `shadow/gravity-field` passes with no errors. Fix any drawing spill, nondeterminism, missing metadata, or checker-reported loop seam in this module before continuing.

## Task 3: Regenerate effect registry and documentation

**Files:**
- Modify (generated): `src/fx/index.js`
- Modify (generated): `docs/CATALOG.md`
- Modify (generated): `README.md`

- [ ] **Step 1: Regenerate generated outputs**

Run: `node tools/index.mjs`
Expected: output reports one additional effect and updates the generated registry, catalog, and README category counts.

- [ ] **Step 2: Verify generated outputs refer to the new ID**

Run: `git diff -- src/fx/index.js docs/CATALOG.md README.md`
Expected: one new `shadow/gravity-field` import/registry entry and catalog row; README total and shadow-category count reflect the new effect. No unrelated generated changes should appear.

## Task 4: Inspect animation and verify Godot export metadata

**Files:**
- Generated locally: `records/shadow/gravity-field/contact.png`, `gravity-field.png`, `gravity-field.json`, and optional animation preview.

- [ ] **Step 1: Render a contact sheet and an animated preview**

Run: `node tools/render.mjs shadow/gravity-field --gif --sheet --all`
Expected: files are written under `records/shadow/gravity-field/`; the contact sheet includes all frames and the GIF demonstrates the loop.

- [ ] **Step 2: Inspect the output visually at native scale**

Open `records/shadow/gravity-field/contact.png` and `records/shadow/gravity-field/anim.gif`.
Expected: the circle reads as a bounded field, motion clearly travels around and inward, the core is identifiable, the effect remains legible at 1×, and the final-to-first transition does not pop. If any requirement fails, revise the drawing and rerun Tasks 2–4.

- [ ] **Step 3: Confirm sprite-sheet JSON values**

Run: `node -e "const j=JSON.parse(require('node:fs').readFileSync('records/shadow/gravity-field/gravity-field.json','utf8')); console.log(JSON.stringify(j.meta.pixelfx))"`
Expected: `loop` is `true`, `frameSize` is `[144,144]`, `fps` is `30`, and `pivot` is `[72,72]`; `image` points to `gravity-field.png`.

- [ ] **Step 4: Run final targeted validation and review the diff**

Run: `node tools/check.mjs shadow/gravity-field; git diff --check; git status --short`
Expected: checker reports no errors, `git diff --check` reports no whitespace errors, and only the new effect plus its generated index/catalog/README updates remain as intended. Do not add generated `records/` previews to the commit.
