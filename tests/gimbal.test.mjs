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
  "a click at the right edge turns the camera right by half the horizontal FOV (32.09 deg at zoom 1)": () => {
    // pan positive is left, so right is smaller: 10 - 32.09
    eq(click(1, 0.5), { pan: -22.09, tilt: 5 });
    eq(click(0, 0.5), { pan: 42.09, tilt: 5 });
  },
  "a click at the top edge tilts up by half the vertical FOV (20.04 deg), the bottom edge down": () => {
    eq(click(0.5, 0), { pan: 10, tilt: 25.04 });
    eq(click(0.5, 1), { pan: 10, tilt: -15.04 });
  },
  "the angle is atan, not linear: a quarter of the width is less than a quarter of the FOV": () => {
    // atan(0.5 * 0.627) = 17.41 deg; linear would give 16.05 deg
    eq(click(0.75, 0.5).pan, -7.41);
  },
  "zoom 2 halves the tangent: the edge click is 17.41 deg, not 32.09": () => {
    eq(click(1, 0.5, 2).pan, -7.41);
    eq(click(0.5, 0, 2).tilt, 15.34);
  },
  "mirror flips the pan, never the tilt": () => {
    eq(click(1, 0, 1, true), { pan: 42.09, tilt: 25.04 });
    eq(click(1, 0, 1, false), { pan: -22.09, tilt: 25.04 });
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
