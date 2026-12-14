import { fit, TAU, ease, smooth } from "../../core/index.js";

export const meta = {
  name: "Slot select pulse",
  desc: "A precise four-corner targeting frame with a quiet perimeter scan and a breathing frost-cyan edge, marking the currently eligible peg slot without obscuring the peg.",
  tags: ["ui", "shop", "selection", "target", "peg", "loop"],
  size: [64, 64],
  origin: [32, 32],
  duration: 1.2,
  loop: true,
  fps: 30,
  bg: "dark",
  options: {
    palette: ["#12313B", "#176477", "#168FA5", "#22D3EE", "#8BEAF5", "#DDFBFF", "#FFFFFF"],
  },
};

const CORNERS = [
  [-22, -18, 1, 1],
  [22, -18, -1, 1],
  [22, 18, -1, -1],
  [-22, 18, 1, -1],
];

// A screen-aligned targeting frame. The open center keeps the peg silhouette and slot
// geometry readable; no simulated particles or random state are needed for this loop.
export function draw(p, t, o) {
  const C = fit(o.palette, 7);
  const phase = (t / meta.duration) * TAU;
  const breath = 0.5 + 0.5 * Math.sin(phase - Math.PI / 2);
  const scan = (t / meta.duration) % 1;
  const hot = 0.5 + 0.5 * Math.sin(phase + 0.4);

  // Four crisp corner brackets form the primary selection silhouette.
  for (const [cx, cy, sx, sy] of CORNERS) {
    const x = cx - sx * 8;
    const y = cy - sy * 8;
    // A restrained 2 px bracket gives the frame a stable silhouette after downscaling.
    // The secondary pixel is slightly dimmer, keeping the inner edge crisp rather than bulky.
    p.line(cx, y, cx, cy, (u) => u < 0.18 ? C[6] : C[3]);
    p.line(cx - sx, y, cx - sx, cy, C[2], 0.72);
    p.line(cx, cy, x, cy, (u) => u < 0.18 ? C[6] : C[3]);
    p.line(cx, cy - sy, x, cy - sy, C[2], 0.72);
    p.glow(cx - sx * 2, cy - sy * 2, 5 + breath * 2, C[3], 0.14 + breath * 0.12);
    p.dot(cx - sx * 1, cy - sy * 1, C[6], 0.75 + hot * 0.25);
  }

  // Fine rails stop short of the corners, so the frame reads as a targeting reticle,
  // not a solid box around the selected peg.
  const rail = C[1];
  p.line(-9, -18, 9, -18, rail, 0.48);
  p.line(-9, 18, 9, 18, rail, 0.48);
  p.line(-22, -6, -22, 6, rail, 0.48);
  p.line(22, -6, 22, 6, rail, 0.48);

  // A single luminous scan point travels the perimeter; its position is periodic at
  // t = 0 and t = duration, avoiding a loop seam.
  // The four eased segments meet exactly at each corner, so the scan has no positional jumps.
  const perimeter = scan * 4;
  const side = Math.floor(perimeter) % 4;
  const u = ease.inOutSine(perimeter - Math.floor(perimeter));
  let px = 0, py = 0;
  if (side === 0) [px, py] = [-22 + 44 * u, -18];
  else if (side === 1) [px, py] = [22, -18 + 36 * u];
  else if (side === 2) [px, py] = [22 - 44 * u, 18];
  else [px, py] = [-22, 18 - 36 * u];
  p.glow(px, py, 7, C[4], 0.38 + 0.18 * hot);
  p.circle(px, py, 1.6, C[6]);

  // Small midpoint ticks pulse in alternating pairs to guide the eye across the frame.
  const tick = 0.45 + 0.55 * smooth(0.05, 0.95, 0.5 + 0.5 * Math.sin(phase + Math.PI / 2));
  p.line(-2, -25, 2, -25, C[4], 0.35 + tick * 0.55);
  p.line(-2, 25, 2, 25, C[4], 0.35 + (1 - tick) * 0.55);
  p.line(-29, -2, -29, 2, C[4], 0.35 + (1 - tick) * 0.55);
  p.line(29, -2, 29, 2, C[4], 0.35 + tick * 0.55);

  // Keep the glow restrained: contrast comes from the pixel edge, not a broad bloom.
  p.glow(0, 0, 25, C[2], 0.035 + breath * 0.025);
}
