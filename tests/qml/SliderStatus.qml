import QtQuick
import "../.."
import "../../lib/describe.mjs" as Describe
import "../../lib/values.mjs" as Values
import "../fixtures/tiny2lite.description.mjs" as Lite

// The sliders of the Picture card show the camera's description and state: a leaf the state
// lists in `unread` (exposure time and gain while the exposure is automatic, obsbot4linux #366)
// shows "–" and not the last value kept in the state, and a slider with hideNoEffect (focus
// position) is hidden for a camera whose description marks the leaf as having no effect. Uses
// the Tiny 2 Lite description synced from obsbot4linux (1.1.0) and the widget's own value rules
// (lib/values.mjs). Run by scripts/check-components.sh.
Item {
    id: test

    property int failed: 0
    property int passed: 0

    property var device: Object.assign({
        available: true,
        support: "tested"
    }, Lite.default)
    property var state: ({
            available: true,
            pending: {},
            unread: ["exposure.time", "exposure.gain"],
            asleep: false,
            exposure: {
                mode: "auto",
                time: 33000,
                gain: 240
            },
            focus: {
                mode: "manual",
                position: 12
            }
        })

    // The part of CameraLink the sliders read; `revision` tells the bindings
    QtObject {
        id: link
        property int revision: 0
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
        function set(path, value) {
        }
    }

    SettingSlider {
        id: gain
        link: link
        path: "exposure.gain"
        text: "Gain"
    }
    SettingSlider {
        id: focus
        link: link
        path: "focus.position"
        text: "Focus position"
        hideNoEffect: true
    }

    function check(name, ok) {
        if (ok) {
            passed += 1;
        } else {
            failed += 1;
            console.log("FAIL " + name);
        }
    }

    function reveal(next) {
        test.state = Object.assign({}, test.state, next);
        link.revision += 1;
    }

    Component.onCompleted: {
        check("unread gain: no value", gain.shownValue === null && gain.formatValue(gain.value) === "–");
        // the camera is read again (exposure manual): the value shows
        reveal({
            unread: [],
            exposure: {
                mode: "manual",
                time: 33000,
                gain: 240
            }
        });
        check("read gain: its value", gain.shownValue === 240 && gain.formatValue(gain.value) !== "–");
        reveal({
            unread: ["exposure.gain"],
            exposure: {
                mode: "auto",
                time: 33000,
                gain: 240
            }
        });
        check("unread again: no value", gain.shownValue === null && gain.formatValue(gain.value) === "–");

        // the synced description is the tool's 1.1.0, where the manual focus measurement
        // (obsbot4linux #99) gives the position an effect: slider shown. A camera whose description
        // marks it as having no effect (as 1.0.x did for the Tiny 2 Lite) must not get the slider.
        check("focus position with effect is shown", focus.visible);
        const none = JSON.parse(JSON.stringify(Lite.default));
        none.settings["focus.position"].no_effect = true;
        test.device = Object.assign({
            available: true,
            support: "tested"
        }, none);
        link.revision += 1;
        check("focus position without effect is hidden", !focus.visible);
        check("the other sliders stay", gain.visible);
        test.device = Object.assign({
            available: true,
            support: "tested"
        }, JSON.parse(JSON.stringify(Lite.default)));
        link.revision += 1;
        check("focus position shown again with the synced description", focus.visible);

        // the position does nothing until the focus is manual: greyed out, with the reason
        reveal({
            focus: {
                mode: "continuous",
                position: 12
            }
        });
        check("focus position blocked while continuous", !focus.enabled && focus.label.indexOf(" · needs focus.mode = manual") >= 0);
        reveal({
            focus: {
                mode: "manual",
                position: 12
            }
        });
        check("focus position enabled in manual", focus.enabled && focus.label.indexOf("needs") < 0);

        console.log("check-components: " + passed + " passed, " + failed + " failed");
        Qt.exit(failed === 0 && passed > 0 ? 0 : 1);
    }
}
