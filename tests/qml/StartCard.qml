import QtQuick
import "../.."
import "../../lib/describe.mjs" as Describe
import "../../lib/values.mjs" as Values
import "../../lib/labels.mjs" as Labels
import "../../lib/start.mjs" as Start
import "../fixtures/tiny2lite.description.mjs" as Lite

// The Start card (StartSection with StartChips and StartSlider) against the Tiny 2 Lite
// description synced from obsbot4linux 1.5.0: "Not set" shows for a leaf the camera does not
// store and can be picked only where the daemon takes a null; a pick that needs an unset
// requirement sends one patch with the requirement first; a requirement that holds another
// value blocks the control with the reason; values the daemon refuses are never sent. Run by
// scripts/check-components.sh.
Item {
    id: test

    property int failed: 0
    property int passed: 0
    readonly property string p: "power_on.settings."

    property var device: Object.assign({
        available: true,
        support: "tested"
    }, Lite.default)
    property var state: unset()
    // The patches the card sent, in order
    property var sent: []

    function unset() {
        return {
            available: true,
            pending: {},
            unread: [],
            asleep: false,
            power_on: {
                settings: {
                    exposure: {
                        compensation: null,
                        mode: null,
                        region: null
                    },
                    focus: {
                        mode: null,
                        region: null
                    },
                    image: {
                        contrast: null,
                        hue: null,
                        saturation: null,
                        sharpness: null,
                        white_balance: {
                            auto: null,
                            temperature: null
                        }
                    },
                    tracking: {
                        profile: null
                    }
                }
            }
        };
    }

    // The part of CameraLink the card reads; `revision` tells the bindings
    QtObject {
        id: link
        property int revision: 0
        readonly property var device: test.device
        readonly property var camState: test.state
        readonly property var link: ({
                own: null
            })
        function has(path) {
            return revision >= 0 && Describe.has(test.device, path);
        }
        function setting(path) {
            return revision >= 0 ? Describe.setting(test.device, path) : null;
        }
        function value(path) {
            return revision >= 0 ? Values.shown(test.state, null, path) : null;
        }
        function status(path) {
            return revision >= 0 ? Values.status(test.state, null, path) : "unread";
        }
        function blocked(path) {
            return revision >= 0 ? Describe.blocked(test.device, test.state, path) : null;
        }
        function startChoices(path, labels) {
            return revision >= 0 ? Start.choices(test.device, path, labels) : [];
        }
        function startGate(path) {
            return revision >= 0 ? Start.gate(test.device, test.state, null, path) : null;
        }
        function startPatch(path, value) {
            return revision >= 0 ? Start.patch(test.device, test.state, null, path, value) : null;
        }
        function setPatch(patch) {
            test.sent = test.sent.concat([patch]);
        }
        function set(path, value) {
            setPatch({
                [path]: value
            });
        }
    }

    QtObject {
        id: ctl
        readonly property var link: link
        readonly property bool available: true
        function labels(path) {
            return Labels.labelsFor(path);
        }
        function cardEnabled(card) {
            return true;
        }
    }

    StartSection {
        id: card
        width: 400
        ctl: ctl
        expanded: true
    }

    // The StartChips or StartSlider of a path inside the card
    function control(item, path) {
        for (const child of item.children) {
            if (child.path === path && child.visible)
                return child;
            const found = control(child, path);
            if (found !== null)
                return found;
        }
        return null;
    }
    function chipsOf(row) {
        for (const child of row.children)
            if (child.selectionChanged !== undefined && child.showCheck !== undefined)
                return child;
        return null;
    }
    function clickChip(row, label) {
        chipsOf(row).click(row.chipIndex(row.options.indexOf(label)));
    }
    function clearButton(slider) {
        for (const child of slider.children)
            if (child.iconName === "close")
                return child;
        return null;
    }

    function check(name, ok, detail) {
        if (ok) {
            passed += 1;
        } else {
            failed += 1;
            console.log("FAIL " + name + (detail !== undefined ? ": " + JSON.stringify(detail) : ""));
        }
    }
    function sentNow(name, want) {
        const got = test.sent;
        test.sent = [];
        check(name, JSON.stringify(got) === JSON.stringify(want), got);
    }
    function change(edit) {
        const next = JSON.parse(JSON.stringify(test.state));
        edit(next.power_on.settings);
        test.state = next;
        link.revision += 1;
    }

    Component.onCompleted: {
        const profile = control(card, p + "tracking.profile");
        const exposure = control(card, p + "exposure.mode");
        const metering = control(card, p + "exposure.region");
        const comp = control(card, p + "exposure.compensation");
        const wb = control(card, p + "image.white_balance.auto");
        const temp = control(card, p + "image.white_balance.temperature");
        const contrast = control(card, p + "image.contrast");
        check("all twelve rows are there", Start.START_SETTINGS.every(r => control(card, r.path) !== null));
        check("nothing set: the summary says so", card.summary.indexOf("Nothing set") === 0, card.summary);
        // the camera has not reported the start leaves yet: no claim about them
        const read = test.state;
        test.state = Object.assign({}, read, {
            unread: Start.START_SETTINGS.map(r => r.path)
        });
        link.revision += 1;
        check("all unread: the summary says nothing", card.summary === "", card.summary);
        test.state = read;
        link.revision += 1;

        // "Not set" is the highlighted chip of an unset leaf
        check("unset profile shows Not set", profile.options[profile.currentIndex] === "Not set", profile.currentIndex);
        clickChip(profile, "Sport");
        sentNow("a pick is one set of the leaf", [
            {
                [p + "tracking.profile"]: "sport"
            }
        ]);

        // a dependent leaf from an unset requirement: enabled, says what it adds, sends both
        check("metering usable while exposure is not set", metering.enabled && metering.label.indexOf("also sets Exposure Auto") >= 0, metering.label);
        clickChip(metering, "Global");
        sentNow("metering from unset exposure: exposure first", [
            {
                [p + "exposure.mode"]: "auto",
                [p + "exposure.region"]: "global"
            }
        ]);
        check("patch order: requirement before the leaf", JSON.stringify(Object.keys(Start.patch(test.device, test.state, null, p + "exposure.region", "global"))) === JSON.stringify([p + "exposure.mode", p + "exposure.region"]));

        // "Not set" of a dependent leaf cannot be picked (the daemon refuses a null there)
        change(s => {
            s.exposure.mode = "auto";
            s.exposure.region = "face";
        });
        clickChip(metering, "Not set");
        sentNow("Not set of a dependent leaf sends nothing", []);
        check("the shown chip stays", metering.options[metering.chipIndex(chipsOf(metering).currentIndex)] === "Face");
        // manual exposure is read, never written
        clickChip(exposure, "Manual");
        sentNow("a value outside writable sends nothing", []);
        clickChip(exposure, "Not set");
        sentNow("Not set of exposure is one set of null", [
            {
                [p + "exposure.mode"]: null
            }
        ]);

        // a requirement holding another value blocks the dependents, with the reason
        change(s => {
            s.exposure.mode = "manual";
            s.exposure.region = null;
        });
        check("metering blocked by manual exposure", !metering.enabled && metering.label.indexOf("needs Exposure Auto") >= 0, metering.label);
        check("compensation blocked by manual exposure", !comp.enabled && comp.slider.label.indexOf("needs Exposure Auto") >= 0, comp.slider.label);

        // sliders: "Not set", a clear button only with writable_null
        check("unset contrast shows Not set", contrast.slider.formatValue(contrast.slider.value) === "Not set");
        check("unset contrast: nothing to clear", clearButton(contrast).visible && !clearButton(contrast).enabled);
        check("compensation has no clear button", !clearButton(comp).visible);
        contrast.slider.released(60);
        sentNow("a contrast move is one set", [
            {
                [p + "image.contrast"]: 60
            }
        ]);
        change(s => {
            s.image.contrast = 60;
        });
        check("set contrast shows its value", contrast.slider.formatValue(contrast.slider.value) === "60");
        clearButton(contrast).click();
        sentNow("clear is one set of null", [
            {
                [p + "image.contrast"]: null
            }
        ]);

        // white balance (1.5.0): read-only, only "Not set" can be picked, false is never sent;
        // the temperature is read-only outright
        check("white balance says it is read-only", wb.enabled && wb.label.indexOf("read-only") >= 0, wb.label);
        check("temperature is blocked as read-only", !temp.enabled && temp.slider.label.indexOf("read-only") >= 0, temp.slider.label);
        clickChip(wb, "Auto");
        sentNow("automatic white balance is never written", []);
        clickChip(wb, "Fixed");
        sentNow("fixed white balance is never written", []);
        temp.slider.released(18);
        sentNow("the temperature is never written", []);
        change(s => {
            s.image.white_balance.auto = false;
            s.image.white_balance.temperature = 3800;
        });
        clickChip(wb, "Not set");
        sentNow("Not set clears the white balance with one null", [
            {
                [p + "image.white_balance.auto"]: null
            }
        ]);
        change(s => {
            s.image.white_balance.auto = null;
            s.image.white_balance.temperature = null;
        });

        // the summary lists what is set
        change(s => {
            s.tracking.profile = "sport";
        });
        check("summary lists the set leaves", card.summary === "Tracking profile Sport · Exposure Manual · Contrast 60", card.summary);

        console.log("check-components: " + passed + " passed, " + failed + " failed");
        Qt.exit(failed === 0 && passed > 0 ? 0 : 1);
    }
}
