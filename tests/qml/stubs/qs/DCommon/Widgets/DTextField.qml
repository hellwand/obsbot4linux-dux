import QtQuick

// Stub of the shell's DTextField: only what the widget sets and reads.
Item {
    property string text: ""
    property string placeholderText: ""
    signal accepted

    height: 24
}
