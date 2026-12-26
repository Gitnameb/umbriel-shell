import QtQuick
import Quickshell

// Bell: how many notifications are unseen and, on click, the list of all of them.
ShellButton {
    id: root
    glyph: Notifications.doNotDisturb ? "bell-off" : "bell"
    text: Notifications.unseen > 0 ? Notifications.unseen : ""
    textColor: Notifications.unseen > 0 ? Theme.accent : Notifications.doNotDisturb ? Theme.mutedText : Theme.text
    active: menu.visible
    onClicked: Menus.toggle(menu)

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: Notifications.doNotDisturb ? `${Translations.t.notifications}: ${Translations.t.doNotDisturb}` : Translations.t.notifications
    }
    BarMenu {
        id: menu
        readonly property int contentWidth: 360
        anchorItem: root
        onVisibleChanged: Notifications.listOpen = visible

        Item {
            width: menu.contentWidth
            height: 28
            ShellButton {
                text: Translations.t.doNotDisturb
                glyph: "bell-off"
                textColor: Notifications.doNotDisturb ? Theme.accent : Theme.mutedText
                onClicked: Notifications.doNotDisturb = !Notifications.doNotDisturb
            }
            ShellButton {
                visible: Notifications.all.length > 0
                anchors.right: parent.right
                text: Translations.t.clearAll
                onClicked: Notifications.clearAll()
            }
        }
        Rectangle { width: menu.contentWidth; height: 1; color: Theme.highlight }
        Text {
            visible: Notifications.all.length === 0
            width: menu.contentWidth
            height: 70
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: Translations.t.noNotifications
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
        Flickable {
            visible: Notifications.all.length > 0
            width: menu.contentWidth
            height: Math.min(contentHeight, 460)
            contentHeight: cardColumn.implicitHeight + 6
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: cardColumn
                y: 6
                width: parent.width
                spacing: 6
                Repeater {
                    model: ScriptModel { values: Notifications.recent }
                    NotificationCard {
                        required property var modelData
                        notification: modelData
                        width: cardColumn.width
                        color: Theme.background
                        onOpened: menu.visible = false
                    }
                }
            }
        }
    }
}
