import QtQuick
import QtQuick.Shapes

// Battery as full as its level. Plugged in it has a bolt, and while it charges a glow runs along its outline.
Item {
    id: root
    property real size: 1
    readonly property color outline: Qt.alpha(Battery.color, 0.6)
    readonly property color glow: Theme.text
    // How far the glow has got, from 0 to 1, and how much is left of it.
    property real reach: 0
    property real shine: 0

    implicitWidth: 25 * size
    implicitHeight: 16 * size

    component Outline: Item {
        id: shape
        property color color
        width: 25
        height: 12
        Rectangle {
            width: 23
            height: 12
            radius: 3.5
            color: "transparent"
            border { width: 1.2; color: shape.color }
        }
        Rectangle {
            x: 23.5
            y: 4
            width: 1.5
            height: 4
            radius: 0.75
            color: shape.color
        }
    }

    Item {
        width: 25
        height: 12
        y: 2 * root.size
        scale: root.size
        transformOrigin: Item.TopLeft

        Outline { color: root.outline }
        // The part that is empty, so that the level can be told at a glance.
        Rectangle {
            id: track
            x: 2.5
            y: 2.5
            width: 18
            height: 7
            radius: 1.5
            color: Qt.alpha(Battery.color, 0.15)
        }
        Rectangle {
            x: track.x
            y: track.y
            // Never so thin that it cannot be seen.
            width: Battery.level > 0 ? Math.max(1.5, track.width * Battery.level) : 0
            height: track.height
            radius: Math.min(1.5, width / 2)
            color: Battery.color
            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 200 } }
        }
        Item {
            visible: root.shine > 0
            width: parent.width * root.reach
            height: parent.height
            clip: true
            opacity: root.shine
            Outline { color: root.glow }
        }
        // Over the level, with an edge that keeps it apart from it.
        Shape {
            visible: Battery.isPlugged
            x: 5.500
            y: -1
            width: 12
            height: 14
            preferredRendererType: Shape.CurveRenderer
            component Bolt: ShapePath {
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: "M7.800 0.700l-6 7.300h3.500l-1.100 5.300l6 -7.300h-3.500z" }
            }
            Bolt { strokeColor: "#14161c"; strokeWidth: 2.4; fillColor: "#14161c" }
            Bolt { strokeColor: "#f5c542"; strokeWidth: 0.7; fillColor: "#f5c542" }
        }
    }

    // With a rest between turns, as the bar is painted again for each step; and none with the bar hidden.
    SequentialAnimation {
        running: Battery.isCharging && root.visible
        loops: Animation.Infinite
        onStopped: root.shine = 0
        PropertyAction { target: root; property: "reach"; value: 0 }
        PropertyAction { target: root; property: "shine"; value: 1 }
        NumberAnimation { target: root; property: "reach"; to: 1; duration: 450; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "shine"; to: 0; duration: 250 }
        PauseAnimation { duration: 1300 }
    }
}
