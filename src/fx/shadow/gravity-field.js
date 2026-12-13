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

function arcSegment(p, radius, start, end, color, alpha) {
  const steps = Math.max(2, Math.ceil((end - start) * radius));
  let [px, py] = point(radius, start);
  for (let i = 1; i <= steps; i++) {
  const angle = start + ((end - start) * i) / steps;
  const [x, y] = point(radius, angle);
  p.line(px, py, x, y, color, alpha);
  px = x;
  py = y;
  }
}

export function draw(p, t, o) {
  const C = fit(o.palette, 8);
  const phase = (((t % D) + D) % D) / D;
  const spin = phase * TAU;

  p.glow(0, 0, R * 0.82, C[3], 0.12);

  for (let i = 0; i < 8; i++) {
  const start = (i * TAU) / 8 + spin;
  arcSegment(p, R, start, start + TAU / 24, C[5], 0.5 + 0.25 * Math.sin(spin + i));
  }
  for (let i = 0; i < 4; i++) {
  const start = (i * TAU) / 4 - spin * 0.5;
  arcSegment(p, R * 0.68, start, start + TAU / 10, C[3], 0.3);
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
  const [tailX, tailY] = moteAt(Math.max(0, age - 0.07), life, startRadius, startAngle, direction, turns);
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
