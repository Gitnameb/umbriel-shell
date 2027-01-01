import QtQuick
import QtQuick.Shapes

// Bell, always there: how many notifications are unseen, or that they are silenced. With something in progress, a ring around
// it tells how far it is. The list is in the launcher.
ShellButton {
    id: root
    readonly property bool hasRing: Tasks.keys.length > 0
    iconScale: hasRing ? 14 / 18 : 1
    glyph: Notifications.doNotDisturb ? "bell-off" : "bell"
    textColor: Notifications.unseen > 0 ? Theme.accentText : Notifications.doNotDisturb ? Theme.mutedText : Theme.text

    // Around the icon.
    Shape {
        id: ring
        visible: root.hasRing
        property real shown: Tasks.progress
        Behavior on shown { NumberAnimation { duration: 300 } }
        x: root.padding + root.iconSize / 2 - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: root.iconSize + 8
        height: width
        preferredRendererType: Shape.CurveRenderer
        component Arc: ShapePath {
            id: arc
            property real part: 1
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: ring.width / 2; centerY: centerX; radiusX: centerX - 1; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * arc.part }
        }
        Arc { strokeColor: Qt.alpha(Theme.text, 0.25) }
        Arc { strokeColor: Theme.accent; part: Math.max(0.02, ring.shown) }
    }
    // On a corner of the bell, for the bar not to move with each one.
    Rectangle {
        visible: Notifications.unseen > 0
        anchors { right: parent.right; top: parent.top; rightMargin: -2; topMargin: 2 }
        width: Math.max(height, number.implicitWidth + 6)
        height: 14
        radius: 7
        color: Theme.accent
        Text {
            id: number
            anchors.centerIn: parent
            text: Notifications.unseen > 9 ? "9+" : Notifications.unseen
            color: Theme.background
            font { family: Theme.fontFamily; pixelSize: 9; weight: Font.Bold }
        }
    }
    Tooltip {
        anchorItem: root
        visible: root.hovered
        text: root.hasRing ? `${Translations.t.tasks}: ${Math.round(Tasks.progress * 100)}%` : Notifications.doNotDisturb ? `${Translations.t.notifications}: ${Translations.t.doNotDisturb}` : Translations.t.notifications
    }
}
