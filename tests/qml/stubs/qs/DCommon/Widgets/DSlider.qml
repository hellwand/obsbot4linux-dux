import QtQuick

// Stub of the shell's DSlider: only what LabeledSlider reads and calls.
Item {
    id: slider

    property bool showValue: true
    property int minimum: 0
    property int maximum: 100
    property int value: 0
    readonly property bool isDragging: false
    signal sliderValueChanged(int newValue)
    signal sliderDragFinished(int finalValue)
}
