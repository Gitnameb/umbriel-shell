import QtQuick

// The wheel of the mouse on a list. By itself, Flickable takes a turn of the wheel as if the list had been thrown with a finger, and
// then the next click only stops it. This one moves it the same but leaves the clicks alone.
WheelHandler {
    id: root
    required property Flickable list
    readonly property real lowest: list.originY - list.topMargin
    readonly property real highest: Math.max(lowest, list.originY + list.contentHeight + list.bottomMargin - list.height)
    // What a click of the wheel moves: three rows, as anywhere else.
    property real distance: 24 * Qt.styleHints.wheelScrollLines
    // Where it is going. Several turns in a row add up.
    property real goal

    // With the place of the pointer, in the window.
    signal scrolled(point place)

    enabled: highest > lowest
    // Qt does not always tell the mouse from the touchpad.
    acceptedDevices: PointerDevice.AllDevices
    target: null
    onWheel: event => {
        // Only touchpads tell pixels: the list follows the fingers.
        if (event.pixelDelta.y !== 0) {
            motion.stop();
            list.contentY = limited(list.contentY - event.pixelDelta.y);
            scrolled(parent.mapToItem(null, event.x, event.y));
        } else if (event.angleDelta.y !== 0) {
            goal = limited((motion.running ? goal : list.contentY) - event.angleDelta.y / 120 * distance);
            motion.restart();
            scrolled(parent.mapToItem(null, event.x, event.y));
        }
    }

    function goTo(y) {
        goal = limited(y);
        if (goal !== list.contentY) {
            motion.restart();
        }
    }
    function limited(y) {
        return Math.max(lowest, Math.min(highest, y));
    }

    readonly property NumberAnimation motion: NumberAnimation {
        target: root.list
        property: "contentY"
        to: root.goal
        duration: 180
        easing.type: Easing.OutCubic
    }
    readonly property Connections interruptions: Connections {
        target: root.list
        function onDraggingChanged() { root.motion.stop(); }
        function onContentHeightChanged() { root.motion.stop(); }
    }
}
