// SPDX-License-Identifier: GPL-3.0-or-later
import { eq, ok } from "./assert.mjs";
import {
  accepts,
  addsText,
  choices,
  gate,
  NOT_SET,
  patch,
  reasonText,
  START_SETTINGS,
  summary,
  valueText,
} from "../lib/start.mjs";
import { labelsFor } from "../lib/labels.mjs";
import { OwnValues } from "../lib/values.mjs";
import { problem, factoryName } from "../lib/usbname.mjs";
import tiny2lite from "./fixtures/tiny2lite.description.mjs";

const lite = Object.assign({ available: true, support: "tested" }, tiny2lite);
const P = "power_on.settings.";

// The start block as obsbot4linux 1.5.0 reads it from a camera with nothing stored: every leaf null
function unsetState() {
  return {
    available: true,
    pending: {},
    unread: [],
    asleep: false,
    power_on: {
      settings: {
        exposure: { compensation: null, mode: null, region: null },
        focus: { mode: null, region: null },
        image: {
          contrast: null,
          hue: null,
          saturation: null,
          sharpness: null,
          white_balance: { auto: null, temperature: null },
        },
        tracking: { profile: null },
      },
    },
  };
}

function withSettings(change) {
  const s = unsetState();
  change(s.power_on.settings);
  return s;
}

export const tests = {
  // A row the description lacks would never show; a typo in a path would hide it silently
  "every start row is a leaf of the Tiny 2 Lite's description": () => {
    eq(START_SETTINGS.length, 12);
    for (const r of START_SETTINGS)
      ok(lite.settings[r.path], `${r.path} is in the description`);
  },

  // null is "not set": the daemon takes a set of null only where writable_null says so (the
  // dependent leaves are cleared with their requirement and refuse null themselves)
  "Not set can be picked exactly where the description allows a null write":
    () => {
      const clearable = START_SETTINGS.filter((r) =>
        accepts(lite, r.path, null),
      ).map((r) => r.path.slice(P.length));
      eq(clearable, [
        "tracking.profile",
        "focus.mode",
        "exposure.mode",
        "image.white_balance.auto",
        "image.contrast",
        "image.saturation",
        "image.sharpness",
        "image.hue",
      ]);
      for (const dependent of [
        "focus.region",
        "exposure.region",
        "exposure.compensation",
        "image.white_balance.temperature",
      ])
        eq(accepts(lite, P + dependent, null), false, dependent);
    },

  // The chips show what the camera may report; only what the daemon takes can be picked
  "chips: Not set first; values outside writable show but cannot be picked":
    () => {
      eq(choices(lite, P + "exposure.mode", labelsFor(P + "exposure.mode")), [
        { value: null, label: NOT_SET, selectable: true },
        { value: "auto", label: "Auto", selectable: true },
        { value: "manual", label: "Manual", selectable: false },
      ]);
      eq(
        choices(lite, P + "exposure.region", labelsFor(P + "exposure.region")),
        [
          { value: null, label: NOT_SET, selectable: false },
          { value: "face", label: "Face", selectable: true },
          { value: "global", label: "Global", selectable: true },
        ],
      );
      // a read-only bool with writable_null (1.5.0): the white balance can only be cleared
      eq(choices(lite, P + "image.white_balance.auto", {}), [
        { value: null, label: NOT_SET, selectable: true },
        { value: true, label: "Auto", selectable: false },
        { value: false, label: "Fixed", selectable: false },
      ]);
      eq(choices(lite, P + "image.contrast", {}), []);
    },

  "a number is accepted within its bounds only": () => {
    ok(accepts(lite, P + "image.contrast", 0), "0");
    ok(accepts(lite, P + "image.contrast", 100), "100");
    eq(accepts(lite, P + "image.contrast", 101), false);
    eq(accepts(lite, P + "image.contrast", "50"), false);
    eq(accepts(lite, "power_on.start.pose", null), false);
  },

  // The tool's apply order: the requirement before the leaf that needs it, in one set
  "a dependent leaf set from an unset requirement sets the requirement first":
    () => {
      const state = unsetState();
      const g = gate(lite, state, null, P + "exposure.compensation");
      eq(g, {
        block: null,
        adds: [{ path: P + "exposure.mode", equals: "auto" }],
      });
      const out = patch(lite, state, null, P + "exposure.compensation", 12);
      eq(Object.keys(out), [P + "exposure.mode", P + "exposure.compensation"]);
      eq(out, {
        [P + "exposure.mode"]: "auto",
        [P + "exposure.compensation"]: 12,
      });
      eq(addsText(lite, g, labelsFor), "also sets Exposure Auto");
      eq(patch(lite, state, null, P + "focus.region", "global"), {
        [P + "focus.mode"]: "continuous",
        [P + "focus.region"]: "global",
      });
    },

  // Since 1.5.0 the start white balance is read-only with writable_null: the daemon takes only
  // null, so a set of false (or true) would be refused; the temperature is read-only outright
  "a read-only leaf with writable_null is only ever cleared": () => {
    const wb = P + "image.white_balance.auto";
    const temp = P + "image.white_balance.temperature";
    const state = withSettings((s) => {
      s.image.white_balance.auto = false;
      s.image.white_balance.temperature = 3800;
    });
    eq(accepts(lite, wb, null), true);
    eq(accepts(lite, wb, false), false);
    eq(accepts(lite, wb, true), false);
    eq(patch(lite, state, null, wb, false), null);
    eq(patch(lite, state, null, wb, true), null);
    eq(patch(lite, state, null, wb, null), { [wb]: null });
    // not blocked, and the row says why it offers only Not set
    const g = gate(lite, state, null, wb);
    eq(g, { block: null, adds: [], clearOnly: true });
    eq(reasonText(lite, g, labelsFor), "read-only, can only be cleared");
    // the temperature: read-only, no null write, nothing can be sent
    eq(gate(lite, state, null, temp).block, { reason: "readonly" });
    eq(reasonText(lite, gate(lite, state, null, temp), labelsFor), "read-only");
    eq(patch(lite, state, null, temp, 3000), null);
    eq(patch(lite, state, null, temp, null), null);
    // a camera that is not there blocks the clear as well
    const off = Object.assign({}, lite, { available: false });
    eq(gate(off, state, null, wb).block, { reason: "unavailable" });
    // a read-only leaf without writable_null is not clearable
    eq(accepts(lite, P + "image.contrast", null), true);
    eq(
      accepts({ settings: { x: { type: "bool", readonly: true } } }, "x", null),
      false,
    );
  },

  "a dependent leaf whose requirement holds is set alone": () => {
    const state = withSettings((s) => {
      s.exposure.mode = "auto";
      s.exposure.region = "face";
    });
    eq(gate(lite, state, null, P + "exposure.region"), {
      block: null,
      adds: [],
    });
    eq(patch(lite, state, null, P + "exposure.region", "global"), {
      [P + "exposure.region"]: "global",
    });
  },

  // The widget never overwrites a value set elsewhere (the CLI) to make room for another
  "a requirement that holds another value blocks the dependent, with the reason":
    () => {
      const state = withSettings((s) => {
        s.exposure.mode = "manual";
      });
      const g = gate(lite, state, null, P + "exposure.compensation");
      eq(g.block, {
        reason: "requires",
        needs: [{ path: P + "exposure.mode", equals: "auto" }],
      });
      eq(reasonText(lite, g, labelsFor), "needs Exposure Auto");
      eq(patch(lite, state, null, P + "exposure.compensation", 12), null);
    },

  // A requirement never read is not known to be unset: the widget does not guess
  "an unread requirement blocks the dependent": () => {
    const state = unsetState();
    state.unread = [P + "focus.mode"];
    eq(gate(lite, state, null, P + "focus.region").block.reason, "requires");
  },

  // The widget's own value counts at once: a pick of Auto frees metering before the reply
  "an own value in flight satisfies the requirement": () => {
    const own = new OwnValues();
    own.add(7, { [P + "exposure.mode"]: "auto" });
    eq(gate(lite, unsetState(), own, P + "exposure.region"), {
      block: null,
      adds: [],
    });
  },

  "clearing a leaf is one set of null; a dependent cannot be cleared alone":
    () => {
      const state = withSettings((s) => {
        s.exposure.mode = "auto";
        s.exposure.compensation = 12;
        s.image.contrast = 60;
      });
      eq(patch(lite, state, null, P + "image.contrast", null), {
        [P + "image.contrast"]: null,
      });
      eq(patch(lite, state, null, P + "exposure.mode", null), {
        [P + "exposure.mode"]: null,
      });
      eq(patch(lite, state, null, P + "exposure.compensation", null), null);
      // a value outside writable is never sent
      eq(patch(lite, state, null, P + "exposure.mode", "manual"), null);
      eq(patch(lite, state, null, P + "image.white_balance.auto", true), null);
      eq(patch(lite, state, null, P + "image.white_balance.auto", null), {
        [P + "image.white_balance.auto"]: null,
      });
    },

  "an unavailable camera blocks every start control": () => {
    const off = Object.assign({}, lite, { available: false });
    eq(gate(off, unsetState(), null, P + "image.contrast").block, {
      reason: "unavailable",
    });
    eq(patch(off, unsetState(), null, P + "image.contrast", 50), null);
  },

  "values as text: Not set for null, units from the description": () => {
    eq(valueText(lite, P + "image.contrast", null, {}), NOT_SET);
    eq(
      valueText(lite, P + "image.white_balance.temperature", 3800, {}),
      "3800 K",
    );
    eq(
      valueText(
        lite,
        P + "tracking.profile",
        "sport",
        labelsFor(P + "tracking.profile"),
      ),
      "Sport",
    );
    eq(valueText(lite, P + "image.white_balance.auto", false, {}), "Fixed");
  },

  "the summary lists only the leaves that are set": () => {
    eq(summary(lite, unsetState(), null, labelsFor), []);
    const state = withSettings((s) => {
      s.tracking.profile = "sport";
      s.image.contrast = 60;
    });
    eq(summary(lite, state, null, labelsFor), [
      "Tracking profile Sport",
      "Contrast 60",
    ]);
  },

  // obsbot4linux 1.5.0 refuses these names (tiny2lite commands.rs usb_name); the widget must
  // not offer one
  "USB name: the tool's rule, mirrored": () => {
    eq(problem(lite, "Desk Cam"), null);
    eq(problem(lite, "Cam_1 (left).v2-a"), null);
    eq(problem(lite, "x".repeat(31)), null);
    eq(problem(lite, "x".repeat(32)), "at most 31 characters");
    eq(problem(lite, ""), "a name is needed");
    eq(problem(lite, " Desk"), "no space at the start or end");
    eq(problem(lite, "Desk "), "no space at the start or end");
    for (const bad of [
      'Desk "Cam"',
      "Cam$1",
      "Cam\\1",
      "Kamera ä",
      "Cam/1",
      "Cam:1",
    ])
      eq(
        problem(lite, bad),
        "letters, digits, space and . _ ( ) - only",
        JSON.stringify(bad),
      );
    eq(problem({ settings: {} }, "Desk"), "not offered by this camera");
  },

  "the factory name is the description's default, and a valid name": () => {
    eq(factoryName(lite), "OBSBOT Tiny 2 Lite StreamCamera");
    eq(problem(lite, factoryName(lite)), null);
    eq(factoryName({ settings: {} }), null);
  },
};
