import QtQuick

// Stub of the shell's DButton: only what the widget sets; click() does what a click does.
Item {
    id: button

    property string text: ""
    property string iconName: ""
    property string tooltipText: ""
    property color backgroundColor: "transparent"
    property color textColor: "white"
    signal clicked

    function click() {
        if (button.enabled && button.visible)
            button.clicked();
    }

    width: 60
    height: 24
}
