import QtQuick
import qs.Common
import qs.DCommon.Widgets
import "lib/describe.mjs" as Describe
import "lib/format.mjs" as Format

// A number start setting (power_on.settings.*, lib/start.mjs) as a slider: "Not set" while the
// camera stores no value, and a clear button that sets it back to "Not set" where the
// description allows a null write (`writable_null`). Bounds, step and unit come from the
// description. A leaf whose requirement holds another value is blocked with the reason; one
// whose requirement is not set says what a move also sets. One set request per finished move.
Item {
    id: item

    property var link
    property string path: ""
    property string text: ""
    // the reason or the extra leaf as text (lib/start.mjs reasonText, addsText); set by the card
    property string reason: ""
    property string adds: ""

    readonly property var setting: link.setting(path)
    readonly property var bounds: setting === null ? null : Describe.numberSpec(setting)
    readonly property var steps: Describe.sliderScale(bounds)
    readonly property var gate: link.startGate(path)
    readonly property var current: link.status(path) === "unread" ? null : link.value(path)
    readonly property bool clearable: setting !== null && setting.writable_null === true
    readonly property alias slider: bar

    visible: link.has(path) && steps !== null
    enabled: gate.block === null
    opacity: enabled ? 1 : 0.38
    implicitHeight: Math.max(bar.implicitHeight, clearButton.visible ? clearButton.height : 0)

    LabeledSlider {
        id: bar
        anchors.left: parent.left
        anchors.right: clearButton.visible ? clearButton.left : parent.right
        anchors.rightMargin: clearButton.visible ? Theme.spacingS : 0
        anchors.verticalCenter: parent.verticalCenter
        label: item.text + (item.link.status(item.path) === "pending" ? " · pending" : "") + (item.reason !== "" ? " · " + item.reason : item.adds !== "" && item.current === null ? " · " + item.adds : "")
        minimum: 0
        maximum: item.steps !== null ? item.steps.count : 0
        value: item.steps !== null && item.current !== null ? item.steps.toIndex(item.current) : 0
        formatValue: i => item.steps === null ? "" : item.current === null && !bar.dragging ? "Not set" : Format.number(item.steps.toValue(i), item.bounds.precision, item.bounds.unit)
        onReleased: i => {
            const patch = item.steps === null ? null : item.link.startPatch(item.path, item.steps.toValue(i));
            if (patch !== null)
                item.link.setPatch(patch);
            else
                bar.sync();
        }
    }

    DIconButton {
        id: clearButton
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: item.clearable
        enabled: item.current !== null && item.link.startPatch(item.path, null) !== null
        iconName: "close"
        tooltipText: "Not set: the camera keeps its own value at power-on"
        onClicked: {
            const patch = item.link.startPatch(item.path, null);
            if (patch !== null)
                item.link.setPatch(patch);
        }
    }
}
