import QtQuick

// The line of a slider, with its handle. value goes from 0 to 1.
Item {
    id: root
    property real value: 0
    property bool dimmed: false
    readonly property alias isPressed: mouse.pressed
    signal moved(real newValue)
    signal released()
    signal scrolled(int steps)

    implicitHeight: 24
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.raise(Theme.highlight, 1.2)
        Rectangle {
            width: parent.width * root.value
            height: parent.height
            radius: 3
            color: root.dimmed ? Theme.mutedText : Theme.accent
        }
    }
    Rectangle {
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
        onWheel: event => root.scrolled(event.angleDelta.y > 0 ? 1 : -1)
    }
}
