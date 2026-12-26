import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Notification popups, in the top right corner.
PanelWindow {
    visible: Notifications.popups.length > 0
    anchors { top: true; right: true }
    margins { top: 12; right: 12 }
    implicitWidth: 360
    implicitHeight: Math.max(1, column.implicitHeight)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-notifications"

    Column {
        id: column
        width: parent.width
        spacing: 8
        Repeater {
            model: ScriptModel { values: Notifications.popups }
            NotificationCard {
                id: card
                required property var modelData
                notification: modelData
                width: column.width

                // Critical ones wait to be closed by hand.
                Timer {
                    running: !card.critical && card.notification.expireTimeout !== 0 && !card.hovered
                    interval: card.notification.expireTimeout > 0 ? card.notification.expireTimeout : 6000
                    onTriggered: Notifications.hide(card.notification)
                }
            }
        }
    }
}
