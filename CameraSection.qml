import QtQuick
import qs.Common
import qs.DCommon.Widgets
import "lib/format.mjs" as Format
import "lib/usbname.mjs" as UsbName

// Field of view, status LED, mirror and invert, every control on a path of the selected
// camera's description (obsbot4linux)
SectionCard {
    id: section

    property var ctl

    // The camera's USB name (usb.name): every write restarts the camera, so a write is confirmed
    // in place first (as the factory reset is). The name being confirmed, "" while none is.
    property string confirmingName: ""
    readonly property string currentName: typeof ctl.link.value("usb.name") === "string" ? ctl.link.value("usb.name") : ""
    readonly property string factoryName: UsbName.factoryName(ctl.link.device) ?? ""
    readonly property var nameProblem: UsbName.problem(ctl.link.device, nameField.text)
    // the camera is gone for 1-2 s only after the request: a second rename must not go out meanwhile
    readonly property bool nameBlocked: ctl.link.blocked("usb.name") !== null || ctl.link.restarting

    function askName(name) {
        if (UsbName.problem(ctl.link.device, name) !== null || name === currentName)
            return;
        confirmingName = name;
        cancelTimer.restart();
    }
    // One set with usb.name alone (a restart leaf is set alone, lib/link.mjs)
    function writeName() {
        const name = confirmingName;
        confirmingName = "";
        if (UsbName.problem(ctl.link.device, name) !== null)
            return;
        ctl.previewOn = false;
        ctl.link.set("usb.name", name);
    }

    // The value of a path as text, "" while the camera does not report it
    function shown(path) {
        const link = ctl.link;
        return link.has(path) && link.value(path) !== null ? Format.value(link.setting(path), link.value(path), ctl.labels(path)) : "";
    }

    // Read-only info lines from the device's entry; a missing firmware shows as "–"
    readonly property var infoLines: {
        const device = ctl.link.device;
        if (device === null)
            return [];
        return [["Camera", device.name ?? ""], ["Firmware", device.firmware ?? "–"], ["Video device", ctl.videoNode]].filter(l => l[1] !== "");
    }

    title: "Camera"
    collapsible: true
    expanded: false
    visible: ctl.cardEnabled("Camera") && ["zoom.field_of_view", "led.brightness", "led.blink", "image.mirror", "gimbal.invert", "usb.name"].some(p => ctl.link.has(p))
    summary: [shown("zoom.field_of_view"), shown("led.brightness") !== "" ? "LED " + shown("led.brightness") : "", shown("image.mirror") !== "" ? "mirror " + shown("image.mirror").toLowerCase() : "", shown("gimbal.invert") !== "" ? "invert " + shown("gimbal.invert").toLowerCase() : ""].filter(s => s !== "").join(" · ")
    // the camera takes these while asleep too and keeps them when it wakes
    enabled: ctl.available || arranging
    opacity: ctl.available || arranging ? 1 : 0.38
    onExpandedChanged: confirmingName = ""
    // the field starts with the camera's name, and follows it while the user is not editing
    onCurrentNameChanged: {
        if (!nameField.activeFocus)
            nameField.text = currentName;
    }

    // "custom" shows after the zoom was set freely; it cannot be picked
    SettingChips {
        width: parent.width
        link: section.ctl.link
        path: "zoom.field_of_view"
        text: "Field of view"
        labels: section.ctl.labels("zoom.field_of_view")
    }

    SettingSlider {
        width: parent.width
        link: section.ctl.link
        path: "led.brightness"
        text: "Status LED"
    }

    SettingToggle {
        width: parent.width
        link: section.ctl.link
        path: "led.blink"
        text: "Blink status LED"
    }

    SettingToggle {
        width: parent.width
        link: section.ctl.link
        path: "image.mirror"
        text: "Mirror image"
    }

    SettingToggle {
        width: parent.width
        link: section.ctl.link
        path: "gimbal.invert"
        text: "Invert gimbal"
        hint: "Reverses left/right panning"
    }

    // The camera's name in video apps (usb.name); a new one restarts the camera
    Column {
        width: parent.width
        visible: section.ctl.link.has("usb.name")
        spacing: Theme.spacingXS

        StyledText {
            width: parent.width
            elide: Text.ElideRight
            text: "Camera name" + (section.currentName !== "" ? ": " + section.currentName : "") + (section.ctl.link.status("usb.name") === "pending" ? " · pending" : "")
            color: Theme.surfaceText
            font.pixelSize: Theme.fontSizeSmall
        }

        DTextField {
            id: nameField
            width: parent.width
            visible: section.confirmingName === ""
            enabled: !section.nameBlocked
            placeholderText: section.factoryName !== "" ? section.factoryName : "Name"
            Component.onCompleted: text = section.currentName
            onAccepted: section.askName(text)
        }

        StyledText {
            width: parent.width
            visible: section.confirmingName === "" && nameField.text !== section.currentName && section.nameProblem !== null
            wrapMode: Text.WordWrap
            text: "Name: " + (section.nameProblem ?? "")
            color: Theme.error
            font.pixelSize: Theme.fontSizeSmall
        }

        StyledText {
            width: parent.width
            visible: section.confirmingName !== "" || section.ctl.link.restarting
            wrapMode: Text.WordWrap
            text: section.ctl.link.restarting ? "The camera is restarting with its new name and is back in about 20 seconds." : "Rename the camera to \"" + section.confirmingName + "\"? The camera restarts and is gone for about 20 seconds; the preview stops."
            color: section.ctl.link.restarting ? Theme.surfaceVariantText : Theme.error
            font.pixelSize: Theme.fontSizeSmall
        }

        Flow {
            width: parent.width
            spacing: Theme.spacingS

            DButton {
                visible: section.confirmingName === "" && section.factoryName !== ""
                enabled: !section.nameBlocked && section.currentName !== section.factoryName
                text: "Factory name"
                iconName: "undo"
                onClicked: section.askName(section.factoryName)
            }

            DButton {
                visible: section.confirmingName === ""
                enabled: !section.nameBlocked && section.nameProblem === null && nameField.text !== section.currentName
                text: "Rename"
                iconName: "edit"
                tooltipText: section.nameProblem ?? ""
                onClicked: section.askName(nameField.text)
            }

            DButton {
                visible: section.confirmingName !== ""
                text: "Cancel"
                onClicked: section.confirmingName = ""
            }

            DButton {
                visible: section.confirmingName !== ""
                enabled: !section.nameBlocked
                text: "Rename and restart"
                iconName: "restart_alt"
                backgroundColor: Theme.error
                textColor: Theme.onError
                onClicked: section.writeName()
            }
        }
    }

    StyledText {
        width: parent.width
        visible: section.infoLines.length > 0
        wrapMode: Text.WordWrap
        text: section.infoLines.map(l => l[0] + ": " + l[1]).join(" · ")
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
    }

    // A forgotten first click must not stay armed
    Timer {
        id: cancelTimer
        interval: 10000
        onTriggered: section.confirmingName = ""
    }
}
