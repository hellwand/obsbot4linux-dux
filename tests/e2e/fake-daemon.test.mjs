// SPDX-License-Identifier: GPL-3.0-or-later
//
// The widget's link against the real daemon in fake mode (spec 10.3 D, "Acceptance without
// camera"): OBSBOT4LINUXD names the daemon binary, started here as
// `obsbot4linuxd --fake fake-a,fake-b,unknown` on a temporary socket. Run: node --test tests/e2e/

import { test, before, after } from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { existsSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { NodeLink, exchange } from "./node-link.mjs";
import { choices, has, limit } from "../../lib/describe.mjs";
import { marker, unsupportedHint, usable } from "../../lib/devices.mjs";
import { presetSlots } from "../../lib/lists.mjs";
import { moveRequest, moveSpec, stepTarget } from "../../lib/gimbal.mjs";
import { patch as startPatch } from "../../lib/start.mjs";
import { problem as usbNameProblem } from "../../lib/usbname.mjs";
import { HELLO } from "../fixtures/fakes.mjs";

const daemon = process.env.OBSBOT4LINUXD;
const A = "sn:FAKEA0000001";
const B = "sn:FAKEB0000001";
const UNKNOWN = "port:9-3";
let dir;
let sock;
let child;

async function waitForFile(path, ms) {
  const end = Date.now() + ms;
  while (!existsSync(path)) {
    if (Date.now() > end) throw new Error(`${path} did not appear`);
    await new Promise((r) => setTimeout(r, 50));
  }
}

async function connected() {
  const n = new NodeLink(sock, "obsbot4linux-dux e2e");
  n.start();
  await n.until(() => n.link.ready, 20000, "hello reply");
  return n;
}

before(async () => {
  assert.ok(daemon, "set OBSBOT4LINUXD to the obsbot4linuxd binary");
  dir = mkdtempSync(join(tmpdir(), "obsbot-dux-e2e-"));
  sock = join(dir, "obsbot4linux.sock");
  child = spawn(daemon, ["--fake", "fake-a,fake-b,unknown"], {
    env: Object.assign({}, process.env, { OBSBOT4LINUX_SOCKET: sock }),
    stdio: ["ignore", "inherit", "inherit"],
  });
  await waitForFile(sock, 10000);
  await waitForFile(sock + ".test", 10000);
});

after(() => {
  child?.kill("SIGTERM");
  if (dir) rmSync(dir, { recursive: true, force: true });
});

test("hello lists the three fakes; nothing is chosen with two usable devices", async () => {
  const n = await connected();
  try {
    assert.deepEqual(
      n.link.store.devices.map((d) => d.id).sort(),
      [UNKNOWN, A, B].sort(),
    );
    assert.equal(n.link.device(), null);
    const unknown = n.link.store.device(UNKNOWN);
    assert.equal(marker(unknown), "unsupported");
    assert.equal(usable(unknown), false);
    assert.match(unsupportedHint(unknown), /obsbot4linux devices --report/);
  } finally {
    n.stop();
  }
});

// The unit tests rely on tests/fixtures/fakes.mjs, written by hand: its device entries and first
// states must be what the daemon sends. Runs before the tests below change values. firmware and
// video_node are left out (the daemon may fill them in for a fake); on_air is the daemon's probe.
test("the unit tests' fixtures match the fake daemon's hello", async () => {
  const n = await connected();
  try {
    const fields = [
      "id",
      "name",
      "model",
      "support",
      "serial",
      "available",
      "usb",
      "settings",
      "actions",
      "limits",
    ];
    const facts = (d) => Object.fromEntries(fields.map((k) => [k, d[k]]));
    for (const want of HELLO.devices) {
      const got = n.link.store.device(want.id);
      assert.ok(got, `${want.id} is listed`);
      assert.deepEqual(facts(got), facts(want), want.id);
    }
    await n.until(
      () =>
        HELLO.devices.every(
          (d) => n.link.store.state(d.id)?.unread?.length === 0,
        ),
      5000,
      "the first reads",
    );
    const withoutOnAir = (state) => {
      const copy = Object.assign({}, state);
      delete copy.on_air;
      return copy;
    };
    for (const id of Object.keys(HELLO.states))
      assert.deepEqual(
        withoutOnAir(n.link.store.state(id)),
        withoutOnAir(HELLO.states[id].state),
        id,
      );
  } finally {
    n.stop();
  }
});

test("fake-b: unknown group carried, missing groups absent, own values, bounds and presets", async () => {
  const n = await connected();
  try {
    n.run(n.link.pick(B));
    const d = n.link.device();
    assert.equal(has(d, "gimbal"), false);
    assert.equal(has(d, "views"), false);
    assert.deepEqual(
      choices(d, "tracking.mode", {}).map((c) => c.value),
      ["off", "person", "desk"],
    );
    assert.equal(limit(d, "presets"), 5);
    assert.deepEqual(presetSlots(d), [0, 1, 2, 3, 4]);
    assert.equal(typeof n.link.shown("beacon.color"), "string");
  } finally {
    n.stop();
  }
});

test("a value set by another client shows at once (pending or read back)", async () => {
  const n = await connected();
  try {
    n.run(n.link.pick(B));
    const before = n.link.shown("led.brightness");
    const next = before === 4 ? 2 : 4;
    // a second client, as the CLI is: hello, then one set
    const replies = await exchange(
      sock,
      [
        {
          id: 1,
          hello: { protocol: 2, client: "e2e-cli", subscribe: false, live: [] },
        },
        { id: 2, device: B, set: { "led.brightness": next } },
      ],
      2,
    );
    assert.ok(replies[1].ok, JSON.stringify(replies[1]));
    await n.until(
      () => n.link.shown("led.brightness") === next,
      2000,
      "the other client's value",
    );
  } finally {
    n.stop();
  }
});

test("the widget's own set: one request, own value until the reply", async () => {
  const n = await connected();
  try {
    n.run(n.link.pick(B));
    const effects = n.link.set("tracking.mode", "person");
    assert.equal(effects.filter((e) => "write" in e).length, 1);
    n.run(effects);
    assert.equal(n.link.status("tracking.mode"), "own");
    await n.until(() => n.link.own.size === 0, 5000, "the reply");
    assert.equal(n.link.shown("tracking.mode"), "person");
  } finally {
    n.stop();
  }
});

test("a gimbal step on fake-a is one gimbal.move and leaves the tracking mode alone", async () => {
  const n = await connected();
  try {
    n.run(n.link.pick(A));
    const mode = n.link.shown("tracking.mode");
    const target = stepTarget(
      moveSpec(n.link.device()),
      n.link.state().gimbal,
      null,
      Date.now(),
      5,
      0,
    );
    assert.notEqual(target, null, "fake-a reports its pose");
    const r = moveRequest(target);
    const effects = n.link.act(r.action, r.params);
    assert.equal(effects.filter((e) => "write" in e).length, 1);
    n.run(effects);
    await new Promise((res) => setTimeout(res, 500));
    assert.deepEqual(n.failures, []);
    assert.equal(n.link.shown("tracking.mode"), mode);
  } finally {
    n.stop();
  }
});

test("unplugging the selected unsupported device: it goes, nothing is chosen for the user", async () => {
  const n = await connected();
  try {
    n.run(n.link.pick(UNKNOWN));
    const reply = await exchange(sock + ".test", [{ unplug: UNKNOWN }], 1);
    assert.ok(reply[0].ok, JSON.stringify(reply[0]));
    await n.until(() => !n.link.store.device(UNKNOWN), 5000, "the removal");
    assert.equal(n.link.device(), null);
    await exchange(sock + ".test", [{ plug: "unknown" }], 1);
    await n.until(
      () => n.link.store.devices.some((d) => d.support === "unsupported"),
      5000,
      "the re-plug",
    );
  } finally {
    n.stop();
  }
});

// obsbot4linux 1.5.0: a start setting that needs an unset one goes out as one set with the
// requirement first, which the daemon takes (it checks `requires` with the patch applied); a
// clear is a set of null
test("fake-a: a start setting with its unset requirement in one set, then cleared", async () => {
  const n = await connected();
  try {
    n.run(n.link.pick(A));
    const P = "power_on.settings.";
    const state = () => n.link.state();
    assert.equal(n.link.shown(P + "exposure.mode"), null);
    const patch = startPatch(
      n.link.device(),
      state(),
      n.link.own,
      P + "exposure.compensation",
      12,
    );
    assert.deepEqual(Object.keys(patch), [
      P + "exposure.mode",
      P + "exposure.compensation",
    ]);
    n.run(n.link.setPatch(patch));
    await n.until(() => n.link.own.size === 0, 5000, "the reply");
    assert.deepEqual(n.failures, []);
    await n.until(
      () => n.link.shown(P + "exposure.compensation") === 12,
      5000,
      "the stored compensation",
    );
    assert.equal(n.link.shown(P + "exposure.mode"), "auto");
    n.run(
      n.link.setPatch(
        startPatch(
          n.link.device(),
          state(),
          n.link.own,
          P + "exposure.mode",
          null,
        ),
      ),
    );
    await n.until(() => n.link.own.size === 0, 5000, "the reply");
    assert.deepEqual(n.failures, []);
    await n.until(
      () =>
        n.link.shown(P + "exposure.mode") === null &&
        n.link.shown(P + "exposure.compensation") === null,
      5000,
      "both cleared",
    );
  } finally {
    n.stop();
  }
});

// obsbot4linux 1.5.0: the start white balance is read-only with writable_null; the widget builds
// only the clear, and the daemon takes it
test("fake-a: the start white balance is only cleared, never set", async () => {
  const n = await connected();
  try {
    n.run(n.link.pick(A));
    const wb = "power_on.settings.image.white_balance.auto";
    const args = [n.link.device(), n.link.state(), n.link.own, wb];
    assert.equal(startPatch(...args, false), null);
    assert.equal(startPatch(...args, true), null);
    n.run(n.link.setPatch(startPatch(...args, null)));
    await n.until(() => n.link.own.size === 0, 5000, "the reply");
    assert.deepEqual(n.failures, []);
    assert.equal(n.link.shown(wb), null);
  } finally {
    n.stop();
  }
});

// usb.name restarts the camera (the fake is gone for 1 s): one set with the leaf alone, the
// device shows as restarting while it is gone and not after it is back
test("fake-a: a new USB name restarts the camera and it comes back", async () => {
  const n = await connected();
  try {
    n.run(n.link.pick(A));
    assert.equal(usbNameProblem(n.link.device(), "Desk Cam"), null);
    const effects = n.link.set("usb.name", "Desk Cam");
    assert.deepEqual(
      effects.filter((e) => "write" in e).map((e) => JSON.parse(e.write).set),
      [{ "usb.name": "Desk Cam" }],
    );
    n.run(effects);
    assert.equal(n.link.restarting(A), true);
    await n.until(
      () => n.link.device()?.available === false,
      5000,
      "the camera goes",
    );
    assert.equal(n.link.restarting(A), true);
    await n.until(
      () => n.link.device()?.available === true,
      10000,
      "the camera is back",
    );
    assert.equal(n.link.restarting(A), false);
    assert.deepEqual(n.failures, []);
    await n.until(
      () => n.link.shown("usb.name") === "Desk Cam",
      5000,
      "the new name",
    );
    // the daemon refuses a mixed set, so the widget never sends one
    const mixed = n.link.setPatch({ "usb.name": "Other", "led.brightness": 1 });
    assert.equal(mixed.filter((e) => "write" in e).length, 0);
  } finally {
    n.stop();
  }
});
