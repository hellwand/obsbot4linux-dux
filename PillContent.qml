import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets

// Bar pill: the camera icon plus the interactions PluginComponent does not forward. Left and
// right click stay with the pill itself (popout, sleep/wake): the MouseArea takes only the
// wheel and the middle button, the HoverHandler is passive, so the pill keeps its own hover.
Item {
    id: pill

    property var ctl

    // Optional status text slot beside the icon, horizontal bars only
    readonly property bool slotShown: ctl.statusTextInBar && !ctl.isVertical

    implicitWidth: row.implicitWidth
    implicitHeight: ctl.iconSize

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        DIcon {
            // unplugged/unreachable gets its own icon, so it is not mistaken for asleep (videocam_off); a camera in a firmware update has another, so it is not mistaken for unplugged
            name: !pill.ctl.available ? (pill.ctl.link.leasedBy !== "" ? "system_update" : "usb_off") : pill.ctl.live ? "videocam" : "videocam_off"
            color: pill.ctl.live ? Theme.primary : Theme.surfaceVariantText
            // dimmed while the camera is unplugged or unreachable
            opacity: pill.ctl.available ? 1 : 0.38
            size: pill.ctl.iconSize

            // On-air dot: some application (the preview included) is reading the camera
            Rectangle {
                visible: pill.ctl.streaming
                width: Math.round(pill.ctl.iconSize / 4)
                height: width
                radius: width / 2
                anchors.top: parent.top
                anchors.right: parent.right
                color: Theme.error
            }
        }

        // Fixed slot, as wide as the widest possible text, so the pill never changes width
        // (also not while the text is empty). The hidden texts share the visible one's font.
        Item {
            visible: pill.slotShown
            width: Math.ceil(Math.max(m1.implicitWidth, m2.implicitWidth, m3.implicitWidth, m4.implicitWidth, m5.implicitWidth, m6.implicitWidth, m7.implicitWidth))
            height: label.implicitHeight
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                id: m1
                visible: false
                text: "Static"
                font.pixelSize: pill.ctl.textSize
            }

            StyledText {
                id: m2
                visible: false
                text: "Tracking"
                font.pixelSize: pill.ctl.textSize
            }

            StyledText {
                id: m3
                visible: false
                text: "Asleep"
                font.pixelSize: pill.ctl.textSize
            }

            StyledText {
                id: m4
                visible: false
                text: "Offline"
                font.pixelSize: pill.ctl.textSize
            }

            StyledText {
                id: m7
                visible: false
                text: "Updating"
                font.pixelSize: pill.ctl.textSize
            }

            StyledText {
                id: m5
                visible: false
                text: "Unsupported"
                font.pixelSize: pill.ctl.textSize
            }

            StyledText {
                id: m6
                visible: false
                text: "Pick camera"
                font.pixelSize: pill.ctl.textSize
            }

            StyledText {
                id: label
                anchors.horizontalCenter: parent.horizontalCenter
                text: pill.ctl.pillText
                font.pixelSize: pill.ctl.textSize
                color: pill.ctl.live ? Theme.widgetTextColor : Theme.surfaceVariantText
                // dimmed like the usb_off icon
                opacity: pill.ctl.available ? 1 : 0.38
                wrapMode: Text.NoWrap
            }
        }
    }

    Loader {
        id: tooltip
        active: false
        sourceComponent: DTooltip {}
    }

    function showTooltip() {
        if (!ctl.parentScreen || ctl.interactionActive)
            return;
        tooltip.active = true;
        if (!tooltip.item)
            return;
        const screen = ctl.parentScreen;
        const text = ctl.summary;
        if (ctl.isVertical) {
            // a bar on a second screen sits below that screen's origin
            const pos = pill.mapToItem(null, width / 2, height / 2);
            const left = ctl.axis?.edge === "left";
            const x = left ? (ctl.barThickness + ctl.barSpacing + Theme.spacingXS) : (screen.width - ctl.barThickness - ctl.barSpacing - Theme.spacingXS);
            tooltip.item.show(text, x, pos.y + (screen.y > 0 ? ctl.barThickness + ctl.barSpacing : 0), screen, left, !left);
        } else {
            const pos = pill.mapToItem(null, width / 2, 0);
            const tooltipHeight = Theme.fontSizeSmall * 1.5 + Theme.spacingS * 2;
            const y = ctl.axis?.edge === "bottom" ? screen.height - ctl.barThickness - ctl.barSpacing - Theme.spacingXS - tooltipHeight : ctl.barThickness + ctl.barSpacing + Theme.spacingXS;
            tooltip.item.show(text, pos.x, y, screen, false, false);
        }
    }

    function hideTooltip() {
        tooltip.item?.hide();
        tooltip.active = false;
    }

    // Opening the popout (left click) ends the hover
    Connections {
        target: pill.ctl
        function onInteractionActiveChanged() {
            if (pill.ctl.interactionActive)
                pill.hideTooltip();
        }
    }

    // The whole pill, padding included
    Item {
        anchors.fill: parent
        anchors.margins: -Theme.spacingS

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
            onHoveredChanged: hovered ? pill.showTooltip() : pill.hideTooltip()
        }

        MouseArea {
            anchors.fill: parent
            // Switched off, the middle button and the wheel pass on as before
            acceptedButtons: pill.ctl.middleClickTracking ? Qt.MiddleButton : Qt.NoButton
            onClicked: pill.ctl.toggleTracking()
            onWheel: wheel => {
                wheel.accepted = pill.ctl.wheelZoom && pill.ctl.live;
                if (wheel.accepted)
                    pill.ctl.stepZoom(wheel.angleDelta.y / 120);
            }
        }
    }
}
