import QtQuick

// An enum or bool start setting (power_on.settings.*, lib/start.mjs) as single-select chips:
// "Not set" first, then the description's values; "Not set" and values outside `writable` show
// but cannot be picked where the daemon would refuse them. A leaf whose requirement holds
// another value is blocked with the reason; one whose requirement is not set says what a pick
// also sets. One set request per pick (the requirement first, then this leaf).
ChipRow {
    id: row

    property var link
    property string path: ""
    property string text: ""
    // value -> the widget's own name; other values show as text made from the value
    property var labels: ({})
    // the reason or the extra leaf as text (lib/start.mjs reasonText, addsText); set by the card
    property string reason: ""
    property string adds: ""

    readonly property var gate: link.startGate(path)
    readonly property var all: link.startChoices(path, labels)
    readonly property var current: link.value(path)
    readonly property bool unread: link.status(path) === "unread"
    readonly property int currentChoice: unread ? -1 : all.findIndex(c => c.value === current)

    visible: link.has(path) && all.length > 0
    enabled: gate.block === null
    opacity: enabled ? 1 : 0.38
    label: text + (currentChoice < 0 && current !== null ? " (" + String(current) + ")" : "") + (link.status(path) === "pending" ? " · pending" : "") + (reason !== "" ? " · " + reason : adds !== "" && current === null ? " · " + adds : "")
    options: all.map(c => c.label)
    currentIndex: currentChoice
    onSelected: index => {
        const c = row.all[index];
        const patch = c && c.selectable && (c.value !== row.current || row.unread) ? row.link.startPatch(row.path, c.value) : null;
        if (patch !== null)
            row.link.setPatch(patch);
        else
            row.sync();
    }
}
