import QtQuick

// Stub of the shell's DToggle: only what ToggleRow sets.
Item {
    property bool hideText: false
    property bool checked: false
    signal toggled(bool checked)

    width: 40
    height: 24
}
