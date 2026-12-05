// SPDX-License-Identifier: GPL-3.0-or-later
//
// The start picture settings (`power_on.settings.*`, obsbot4linux 1.5.0): values the camera
// applies each time it is powered on. Every one is nullable: null is "Not set", and the camera
// then keeps the value it has at power-on. A leaf with `writable_null` can be cleared with a set
// of null (a read-only leaf with `writable_null`, the start white balance since 1.5.0, takes only
// that null: it can be cleared but never set); a leaf with a `requires` reads null while its requirement does not hold and is cleared
// together with it. What a control offers comes from the description: the values in `writable`,
// a bool's `writable` ("true" / "false"), and null only with `writable_null`.

import {
  blocked,
  humanize,
  sameValue,
  setting,
  writable,
} from "./describe.mjs";
import { number } from "./format.mjs";
import { shown, status } from "./values.mjs";

export const NOT_SET = "Not set";

// The rows of the Start card in their order, with the widget's names (the live controls' names,
// lib/labels.mjs and the Picture and Image cards).
export const START_SETTINGS = [
  { path: "power_on.settings.tracking.profile", text: "Tracking profile" },
  { path: "power_on.settings.focus.mode", text: "Focus" },
  { path: "power_on.settings.focus.region", text: "Focus region" },
  { path: "power_on.settings.exposure.mode", text: "Exposure" },
  { path: "power_on.settings.exposure.region", text: "Metering" },
  {
    path: "power_on.settings.exposure.compensation",
    text: "Backlight compensation",
  },
  { path: "power_on.settings.image.white_balance.auto", text: "White balance" },
  {
    path: "power_on.settings.image.white_balance.temperature",
    text: "Colour temperature",
  },
  { path: "power_on.settings.image.contrast", text: "Contrast" },
  { path: "power_on.settings.image.saturation", text: "Saturation" },
  { path: "power_on.settings.image.sharpness", text: "Sharpness" },
  { path: "power_on.settings.image.hue", text: "Hue" },
];

// The widget's names for the values of a bool start leaf (the white balance: automatic or a fixed
// temperature).
const BOOL_LABELS = {
  "power_on.settings.image.white_balance.auto": {
    true: "Auto",
    false: "Fixed",
  },
};

export function textOf(path) {
  return START_SETTINGS.find((r) => r.path === path)?.text ?? path;
}

// A read-only leaf of a known type that takes a set of null (`readonly` with `writable_null`):
// the one write the daemon accepts on it is clearing it.
export function clearOnly(device, path) {
  const s = setting(device, path);
  return (
    s !== null &&
    s.readonly === true &&
    s.writable_null === true &&
    ["enum", "bool", "number"].includes(s.type)
  );
}

// Whether a set of `value` to the leaf is one the daemon accepts by the description alone:
// null only with writable_null; an enum value in `writable`; a bool value in its `writable`
// when it has one; a number within its bounds.
export function accepts(device, path, value) {
  const s = setting(device, path);
  if (!s) return false;
  if (value === null)
    return (
      clearOnly(device, path) ||
      (writable(device, path) && s.writable_null === true)
    );
  if (!writable(device, path)) return false;
  switch (s.type) {
    case "enum":
      return (
        Array.isArray(s.writable) ? s.writable : (s.values ?? [])
      ).includes(value);
    case "bool":
      return (
        typeof value === "boolean" &&
        (!Array.isArray(s.writable) || s.writable.includes(String(value)))
      );
    case "number":
      return (
        typeof value === "number" &&
        (typeof s.min !== "number" || value >= s.min) &&
        (typeof s.max !== "number" || value <= s.max)
      );
    default:
      return false;
  }
}

// The chips of an enum or bool start leaf: "Not set" (null) first, then the values of the
// description, each { value, label, selectable }. "Not set" can be picked only on a leaf with
// writable_null; on another leaf it only shows that the leaf is not set.
export function choices(device, path, labels) {
  const s = setting(device, path);
  if (!s || (s.type !== "enum" && s.type !== "bool")) return [];
  const values = s.type === "bool" ? [true, false] : (s.values ?? []);
  const names = s.type === "bool" ? (BOOL_LABELS[path] ?? {}) : (labels ?? {});
  const fallback = (v) =>
    s.type === "bool" ? (v ? "On" : "Off") : humanize(v);
  return [
    { value: null, label: NOT_SET, selectable: accepts(device, path, null) },
  ].concat(
    values.map((value) => ({
      value,
      label: names[String(value)] ?? fallback(value),
      selectable: accepts(device, path, value),
    })),
  );
}

// A value of a start leaf as text: "Not set" for null.
export function valueText(device, path, value, labels) {
  if (value === null || value === undefined) return NOT_SET;
  const s = setting(device, path);
  if (s?.type === "number") return number(value, s.precision, s.unit);
  return (
    choices(device, path, labels).find((c) => c.value === value)?.label ??
    String(value)
  );
}

// Whether the control of a start leaf can be used now, and what a set of it adds:
//   { block: null, adds: [] }                      free
//   { block: null, adds: [{path, equals}] }        its requirement is not set: a set writes the
//                                                  requirement first, in the same patch
//   { block: null, adds: [], clearOnly: true }     a read-only leaf that can only be cleared
//   { block: { reason, needs? }, adds: [] }        blocked (lib/describe.mjs blocked); a
//                                                  requirement that holds another value blocks
//                                                  it (the widget never overwrites a value the
//                                                  user set elsewhere to make room)
// state and own: the device's state and the widget's own values (lib/values.mjs).
export function gate(device, state, own, path) {
  const b = blocked(device, state, path);
  const only = clearOnly(device, path);
  if (
    b !== null &&
    b.reason !== "requires" &&
    !(only && b.reason === "readonly")
  )
    return { block: b, adds: [] };
  const needs = [];
  const adds = [];
  for (const r of setting(device, path)?.requires ?? []) {
    const current = shown(state, own, r.path);
    if (sameValue(current, r.equals)) continue;
    if (
      current === null &&
      status(state, own, r.path) !== "unread" &&
      accepts(device, r.path, r.equals)
    )
      adds.push({ path: r.path, equals: r.equals });
    else needs.push({ path: r.path, equals: r.equals });
  }
  if (needs.length > 0)
    return { block: { reason: "requires", needs }, adds: [] };
  return only ? { block: null, adds, clearOnly: true } : { block: null, adds };
}

// The one set patch for a pick of `value` on a start leaf: its unset requirements first (the
// order the daemon applies a patch in), then the leaf. null when the daemon would refuse it.
export function patch(device, state, own, path, value) {
  if (!accepts(device, path, value)) return null;
  const g = gate(device, state, own, path);
  if (g.block !== null) return null;
  const out = {};
  for (const a of g.adds) out[a.path] = a.equals;
  out[path] = value;
  return out;
}

// The reason shown on a blocked control, or "" ("needs Exposure Auto").
export function reasonText(device, g, labelsFor) {
  if (g.block === null)
    return g.clearOnly ? "read-only, can only be cleared" : "";
  if (g.block.reason === "readonly") return "read-only";
  if (g.block.reason !== "requires") return "";
  return (
    "needs " +
    g.block.needs
      .map(
        (n) =>
          textOf(n.path) +
          " " +
          valueText(device, n.path, n.equals, labelsFor(n.path)),
      )
      .join(", ")
  );
}

// What a set adds, as a hint on the control ("also sets Exposure Auto"), or "".
export function addsText(device, g, labelsFor) {
  if (g.adds.length === 0) return "";
  return (
    "also sets " +
    g.adds
      .map(
        (a) =>
          textOf(a.path) +
          " " +
          valueText(device, a.path, a.equals, labelsFor(a.path)),
      )
      .join(", ")
  );
}

// The closed card's summary: the start leaves that are set, "Text value" each; leaves the device
// lacks, unread ones and unset ones are left out.
export function summary(device, state, own, labelsFor) {
  return START_SETTINGS.filter((r) => setting(device, r.path) !== null)
    .map((r) => ({ r, v: shown(state, own, r.path) }))
    .filter((x) => x.v !== null && x.v !== undefined)
    .map(
      (x) =>
        x.r.text + " " + valueText(device, x.r.path, x.v, labelsFor(x.r.path)),
    );
}
