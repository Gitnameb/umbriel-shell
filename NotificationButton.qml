import QtQuick
import QtQuick.Shapes

// Bell: how many notifications are unseen, or that they are silenced; otherwise it is not there. With
// something in progress, a ring around it tells how far it is. The list is in the launcher.
ShellButton {
    id: root
    readonly property bool hasRing: Tasks.keys.length > 0
    visible: Notifications.unseen > 0 || Notifications.doNotDisturb || hasRing
    iconScale: hasRing ? 14 / 18 : 1
    glyph: Notifications.doNotDisturb ? "bell-off" : "bell"
    text: Notifications.unseen > 0 ? Notifications.unseen : ""
    textColor: Notifications.unseen > 0 ? Theme.accentText : Notifications.doNotDisturb ? Theme.mutedText : Theme.text

    // Around the icon.
    Shape {
        id: ring
        visible: root.hasRing
        property real shown: Tasks.progress
        Behavior on shown { NumberAnimation { duration: 300 } }
        x: root.padding + 9 - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26
        preferredRendererType: Shape.CurveRenderer
        component Arc: ShapePath {
            id: arc
            property real part: 1
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: 13; centerY: 13; radiusX: 12; radiusY: 12; startAngle: -90; sweepAngle: 360 * arc.part }
        }
        Arc { strokeColor: Qt.alpha(Theme.text, 0.25) }
        Arc { strokeColor: Theme.accent; part: Math.max(0.02, ring.shown) }
    }
    Tooltip {
        anchorItem: root
        visible: root.hovered
        text: root.hasRing ? `${Translations.t.tasks}: ${Math.round(Tasks.progress * 100)}%` : Notifications.doNotDisturb ? `${Translations.t.notifications}: ${Translations.t.doNotDisturb}` : Translations.t.notifications
    }
}
