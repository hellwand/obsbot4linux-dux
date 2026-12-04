// SPDX-License-Identifier: GPL-3.0-or-later
import { eq, ok } from "./assert.mjs";
import { STEP_BASE_MS, clickTarget } from "../lib/gimbal.mjs";

// the bounds of the Tiny 2 Lite's gimbal.move, with the precision of its description
const spec = {
  pan: { min: -150, max: 150, precision: 0.01 },
  tilt: { min: -90, max: 90, precision: 0.01 },
};
const pose = { pan: 10, tilt: 5 };
const click = (x, y, zoom = 1, mirrored = false, p = pose, last = null) =>
  clickTarget(spec, p, last, 100000, zoom, mirrored, x, y);

export const tests = {
  "a click in the centre does not move the gimbal": () => {
    eq(click(0.5, 0.5), { pan: 10, tilt: 5 });
    eq(click(0.5, 0.5, 3, true), { pan: 10, tilt: 5 });
  },
  "a click at the right edge turns the camera right by half the horizontal FOV (38.75 deg at zoom 1)": () => {
    // pan positive is left, so right is smaller: 10 - 38.75
    eq(click(1, 0.5), { pan: -28.75, tilt: 5 });
    eq(click(0, 0.5), { pan: 48.75, tilt: 5 });
  },
  "a click at the top edge tilts up by half the vertical FOV (24.4 deg), the bottom edge down": () => {
    eq(click(0.5, 0), { pan: 10, tilt: 29.4 });
    eq(click(0.5, 1), { pan: 10, tilt: -19.4 });
  },
  "the angle is atan, not linear: a quarter of the width is less than a quarter of the FOV": () => {
    // atan(0.5 * 0.80258) = 21.8 deg; linear would give 19.4 deg
    eq(click(0.75, 0.5).pan, -11.87);
  },
  "zoom 2 halves the tangent: the edge click is 21.9 deg, not 38.75": () => {
    eq(click(1, 0.5, 2).pan, -11.87);
    eq(click(0.5, 0, 2).tilt, 17.78);
  },
  "mirror flips the pan, never the tilt": () => {
    eq(click(1, 0, 1, true), { pan: 48.75, tilt: 29.4 });
    eq(click(1, 0, 1, false), { pan: -28.75, tilt: 29.4 });
  },
  "the target is clamped to the bounds of gimbal.move": () => {
    eq(click(0, 0.5, 1, false, { pan: 140, tilt: 0 }).pan, 150);
    eq(click(0.5, 0, 1, false, { pan: 0, tilt: 80 }).tilt, 90);
    eq(click(1, 1, 1, false, { pan: -140, tilt: -80 }), { pan: -150, tilt: -90 });
  },
  "no target for a click outside the picture, an unread pose or an unusable zoom": () => {
    eq(click(-0.01, 0.5), null);
    eq(click(0.5, 1.01), null);
    eq(click(Number.NaN, 0.5), null);
    eq(click(0.5, 0.5, 1, false, { pan: null, tilt: 5 }), null);
    eq(click(0.5, 0.5, 0), null);
    eq(click(0.5, 0.5, null), null);
  },
  "no target while the last own move is in flight, one after STEP_BASE_MS": () => {
    const last = { pan: 0, tilt: 0, at: 100000 - STEP_BASE_MS + 1 };
    eq(click(1, 0.5, 1, false, pose, last), null);
    ok(click(1, 0.5, 1, false, pose, { pan: 0, tilt: 0, at: 100000 - STEP_BASE_MS }) !== null);
  },
};
