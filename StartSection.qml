import QtQuick
import qs.Common
import qs.DCommon.Widgets
import "lib/start.mjs" as Start

// The start picture settings (power_on.settings.*, obsbot4linux 1.5.0): what the camera applies
// each time it is powered on (not when it wakes). Every row offers "Not set" where the
// description allows it; a row that needs another one (metering and compensation need Auto
// exposure, the focus region continuous focus, the temperature a fixed white balance) sets that
// one with it while it is not set, and is blocked with the reason while it holds another value.
SectionCard {
    id: section

    property var ctl

    readonly property var rows: Start.START_SETTINGS.filter(r => ctl.link.has(r.path))
    readonly property var setParts: ctl.link.revision >= 0 && ctl.link.link !== null ? Start.summary(ctl.link.device, ctl.link.camState, ctl.link.link.own, p => ctl.labels(p)) : []

    readonly property bool allUnread: rows.every(r => ctl.link.status(r.path) === "unread")

    function reason(path) {
        return Start.reasonText(ctl.link.device, ctl.link.startGate(path), p => ctl.labels(p));
    }
    function adds(path) {
        return Start.addsText(ctl.link.device, ctl.link.startGate(path), p => ctl.labels(p));
    }

    title: "Start settings"
    collapsible: true
    expanded: false
    visible: ctl.cardEnabled("Start") && rows.length > 0
    // "" while the camera has not reported the start leaves yet: "Nothing set" would be a guess
    summary: setParts.length > 0 ? setParts.join(" · ") : allUnread ? "" : "Nothing set: the camera keeps its own values at power-on"
    // stored in the camera (reading them while asleep is not verified: the camera's asleep state is "unknown")
    enabled: ctl.available || arranging
    opacity: ctl.available || arranging ? 1 : 0.38

    Repeater {
        model: section.rows

        // Each control hides itself for a leaf of the other type
        Column {
            id: rowItem
            required property var modelData
            width: parent.width

            StartChips {
                width: parent.width
                stacked: true
                link: section.ctl.link
                path: rowItem.modelData.path
                text: rowItem.modelData.text
                labels: section.ctl.labels(rowItem.modelData.path)
                reason: section.reason(rowItem.modelData.path)
                adds: section.adds(rowItem.modelData.path)
            }

            StartSlider {
                width: parent.width
                link: section.ctl.link
                path: rowItem.modelData.path
                text: rowItem.modelData.text
                reason: section.reason(rowItem.modelData.path)
                adds: section.adds(rowItem.modelData.path)
            }
        }
    }

    StyledText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: "Applied each time the camera is powered on, not when it wakes. Not set: the camera keeps the value it has. Metering, compensation, focus region and temperature are cleared with the setting they need."
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
    }
}
