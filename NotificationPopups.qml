import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Notification popups, in the right corner away from the bar, not to be over its menus.
PanelWindow {
    visible: Notifications.popups.length > 0
    anchors { top: !Settings.barIsOnTop; bottom: Settings.barIsOnTop; right: true }
    margins { top: 12; bottom: 12 + ScreenKeyboard.coveredHeight; right: 12 }
    implicitWidth: 360
    implicitHeight: Math.max(1, column.implicitHeight)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    Region {
        id: blurred
        // Only the cards, not the gaps between them.
        regions: Array.from({ length: cards.count }, (_, i) => cards.itemAt(i)?.blurred).filter(r => r)
    }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-notifications"

    Column {
        id: column
        width: parent.width
        spacing: 8
        Repeater {
            id: cards
            model: ScriptModel { values: Notifications.popups }
            NotificationCard {
                id: card
                required property var modelData
                notification: modelData
                width: column.width
                floating: true
                readonly property Region blurred: PanelRegion { panel: card; isPainted: !card.hasPlainBorder && Settings.panelBorder !== "subtle" }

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
