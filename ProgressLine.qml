import QtQuick

// How far something is, from 0 to 1.
Rectangle {
    id: root
    property real progress: 0
    height: 6
    radius: height / 2
    color: Theme.highlight
    Rectangle {
        width: Math.max(parent.height, parent.width * root.progress)
        height: parent.height
        radius: parent.radius
        color: Theme.accent
        Behavior on width { NumberAnimation { duration: 200 } }
    }
}
