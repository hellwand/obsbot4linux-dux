pragma Singleton
import QtQuick

// Stub of the shell's Theme: only what the tested components read (ChipRow, LabeledSlider,
// SectionCard, the Start card and the Camera card). Not Theme.onError: a property name that
// starts with "on" is a signal handler in QML, so a stub cannot declare it (it reads undefined).
QtObject {
    property int spacingXXS: 1
    property int spacingXS: 2
    property int spacingS: 4
    property int spacingM: 8
    property int spacingL: 12
    property int cornerRadius: 8
    property int buttonHeightS: 24
    property int iconSize: 18
    property color surfaceText: "white"
    property color surfaceVariantText: "gray"
    property color surfaceContainerHigh: "black"
    property color error: "red"
    property int fontSizeSmall: 12
    property int fontSizeMedium: 14
}
