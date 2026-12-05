// SPDX-License-Identifier: GPL-3.0-or-later
//
// The camera's USB name (`usb.name`, obsbot4linux 1.5.0): the name Linux and video apps show
// for the camera. Every write restarts the camera, which is gone for about 20 s.
//
// obsbot4linux refuses a name outside 1 to max_len characters from A-Z a-z 0-9, space and
// ._()-, or with a space at either end (the camera hands the name to its USB gadget as a quoted
// kernel module parameter; a name it cannot take may leave the camera unreachable over USB).
// The description carries only max_len and ascii, so the character rule is mirrored here: the
// widget never offers a name the daemon refuses.

import { setting } from "./describe.mjs";

export const PATH = "usb.name";

// Why `text` cannot be written as the USB name, or null.
export function problem(device, text) {
  const s = setting(device, PATH);
  if (!s) return "not offered by this camera";
  const name = String(text ?? "");
  if (name === "") return "a name is needed";
  if (typeof s.max_len === "number" && name.length > s.max_len)
    return `at most ${s.max_len} characters`;
  if (!/^[A-Za-z0-9 ._()-]*$/.test(name))
    return "letters, digits, space and . _ ( ) - only";
  if (name.startsWith(" ") || name.endsWith(" "))
    return "no space at the start or end";
  return null;
}

// The camera's own name (the description's default), or null.
export function factoryName(device) {
  const d = setting(device, PATH)?.default;
  return typeof d === "string" ? d : null;
}
