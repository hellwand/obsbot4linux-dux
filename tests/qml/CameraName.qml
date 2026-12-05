import QtQuick
import "../.."
import "../../lib/describe.mjs" as Describe
import "../../lib/values.mjs" as Values
import "../fixtures/tiny2lite.description.mjs" as Lite

// The camera name in the Camera card (CameraSection) against the Tiny 2 Lite description synced
// from obsbot4linux 1.5.0. Every write of usb.name restarts the camera, so: a name the daemon
// refuses can never be sent, a valid one is sent only after the in-place confirmation, as one
// set with usb.name alone, and the card says so while the camera restarts. Run by
// scripts/check-components.sh.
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
            unread: [],
            asleep: false,
            usb: {
                name: "OBSBOT Tiny 2 Lite StreamCamera"
            }
        })
    // The set requests the card sent, in order
    property var sent: []

    QtObject {
        id: link
        property int revision: 0
        property bool restarting: false
        readonly property var device: test.device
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
        function choices(path, labels) {
            return revision >= 0 ? Describe.choices(test.device, path, labels) : [];
        }
        function set(path, value) {
            test.sent = test.sent.concat([
                {
                    [path]: value
                }
            ]);
        }
    }

    QtObject {
        id: ctl
        readonly property var link: link
        readonly property bool available: true
        readonly property string videoNode: ""
        property bool previewOn: true
        function labels(path) {
            return ({});
        }
        function cardEnabled(card) {
            return true;
        }
    }

    CameraSection {
        id: card
        width: 400
        ctl: ctl
        expanded: true
    }

    function find(item, test) {
        for (const child of item.children) {
            if (test(child))
                return child;
            const found = find(child, test);
            if (found !== null)
                return found;
        }
        return null;
    }
    function button(text) {
        return find(card, c => c.text === text && c.iconName !== undefined && c.clicked !== undefined);
    }
    function field() {
        return find(card, c => c.placeholderText !== undefined && c.accepted !== undefined);
    }
    function shownText(part) {
        return find(card, c => c.visible && typeof c.text === "string" && c.text.indexOf(part) >= 0 && c.wrapMode !== undefined) !== null;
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

    Component.onCompleted: {
        check("the field starts with the camera's name", field().text === "OBSBOT Tiny 2 Lite StreamCamera", field().text);
        check("the current name shows", shownText("Camera name: OBSBOT Tiny 2 Lite StreamCamera"));
        check("factory name: nothing to restore", !button("Factory name").enabled);
        check("rename: the same name is not sent", !button("Rename").enabled);

        // names obsbot4linux refuses: the button stays off, the reason shows
        for (const bad of ["Desk \"Cam\"", " Desk", "x".repeat(32), "Kamera ä", ""]) {
            field().text = bad;
            button("Rename").click();
            check("refused name cannot be sent: " + JSON.stringify(bad), !button("Rename").enabled && card.confirmingName === "" && test.sent.length === 0);
        }
        field().text = "Desk Cam!";
        check("the reason shows", shownText("letters, digits, space and . _ ( ) - only"));

        // a valid name: the first click only asks, and says the camera restarts
        field().text = "Desk Cam (left)";
        check("valid name can be sent", button("Rename").enabled);
        button("Rename").click();
        sentNow("the first click sends nothing", []);
        check("the confirmation says the camera restarts", shownText("restarts and is gone for about 20 seconds"));
        button("Cancel").click();
        sentNow("cancel sends nothing", []);
        check("cancel: the field is back", field().visible && card.confirmingName === "");

        button("Rename").click();
        button("Rename and restart").click();
        sentNow("confirmed: one set with usb.name alone", [
            {
                "usb.name": "Desk Cam (left)"
            }
        ]);
        check("the preview stops before the restart", ctl.previewOn === false);

        // while the camera restarts the card says so
        link.restarting = true;
        link.revision += 1;
        check("restarting shows", shownText("is restarting with its new name"));
        check("restarting: Rename is blocked until the camera is gone", !button("Rename").enabled);
        link.restarting = false;

        // back with the new name: the field shows it, the factory name can be restored, also
        // confirmed first
        field().text = "left over";
        test.state = Object.assign({}, test.state, {
            usb: {
                name: "Desk Cam (left)"
            }
        });
        link.revision += 1;
        check("the field follows the new name", field().text === "Desk Cam (left)", field().text);
        check("factory name offered", button("Factory name").enabled);
        link.restarting = true;
        link.revision += 1;
        check("restarting: Factory name is blocked", !button("Factory name").enabled);
        link.restarting = false;
        link.revision += 1;
        button("Factory name").click();
        sentNow("factory name: the first click sends nothing", []);
        button("Rename and restart").click();
        sentNow("factory name confirmed: one set of the default", [
            {
                "usb.name": "OBSBOT Tiny 2 Lite StreamCamera"
            }
        ]);

        console.log("check-components: " + passed + " passed, " + failed + " failed");
        Qt.exit(failed === 0 && passed > 0 ? 0 : 1);
    }
}
