import QtQuick

// The line of a slider, with its handle. value goes from 0 to 1.
Item {
    id: root
    property real value: 0
    property bool dimmed: false
    // In how many parts it is divided, with a dot at each end of them; 0 is without dots.
    property int parts: 0
    readonly property alias isPressed: mouse.pressed
    signal moved(real newValue)
    signal released()
    signal scrolled(var event)

    implicitHeight: 24
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 8
        radius: 4
        color: Theme.raise(Theme.highlight, 1.2)
        Rectangle {
            // To the middle of the handle.
            width: handle.x + handle.width / 2
            height: parent.height
            radius: 4
            color: root.dimmed ? Theme.mutedText : Theme.accent
        }
    }
    Repeater {
        model: root.parts > 0 ? root.parts + 1 : 0
        Rectangle {
            required property int index
            readonly property real middle: handle.width / 2 + (root.width - handle.width) * index / root.parts
            readonly property real distance: middle - handle.x - handle.width / 2
            // Not half hidden by the handle.
            visible: Math.abs(distance) > handle.width / 2 + 1
            x: middle - width / 2
            // In the very middle, and not at the nearest whole pixel.
            y: (root.height - height) / 2
            width: 3
            height: 3
            radius: 1.5
            color: distance < 0 ? Qt.alpha(Theme.background, 0.55) : Qt.alpha(Theme.text, 0.55)
        }
    }
    Rectangle {
        id: handle
        x: (parent.width - width) * root.value
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        radius: 8
        color: root.dimmed ? Theme.mutedText : Theme.isLight ? Theme.accent : Theme.text
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        function moveTo(x) {
            root.moved(Math.max(0, Math.min(1, (x - 8) / (width - 16))));
        }
        onPressed: event => moveTo(event.x)
        onPositionChanged: event => moveTo(event.x)
        onReleased: root.released()
        onWheel: event => root.scrolled(event)
    }
}
