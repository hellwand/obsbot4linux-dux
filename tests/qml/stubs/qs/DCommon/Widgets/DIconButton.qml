import QtQuick

// Stub of the shell's DIconButton: only what the widget sets; click() does what a click does.
Item {
    id: button

    property string iconName: ""
    property string tooltipText: ""
    property string variant: ""
    signal clicked

    function click() {
        if (button.enabled)
            button.clicked();
    }

    width: 24
    height: 24
}
