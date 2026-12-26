import QtQuick
import Quickshell

// Every notification still kept, newest first.
Item {
    id: root
    signal opened()

    function reveal(card) {
        list.contentY = Math.max(0, Math.min(Math.max(list.contentY, card.y + card.height - list.height), card.y));
    }

    Text {
        id: title
        x: 8
        height: 28
        verticalAlignment: Text.AlignVCenter
        text: Translations.t.notifications
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: 17 }
    }
    ShellButton {
        visible: Notifications.all.length > 0
        anchors.right: parent.right
        focusable: true
        text: Translations.t.clearAll
        onClicked: Notifications.clearAll()
    }
    Text {
        visible: Notifications.all.length === 0
        anchors.centerIn: parent
        text: Translations.t.noNotifications
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    Flickable {
        id: list
        anchors { top: title.bottom; topMargin: 10; bottom: parent.bottom; left: parent.left; right: parent.right }
        contentHeight: cards.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: cards
            width: parent.width
            spacing: 6
            bottomPadding: 6
            Repeater {
                model: ScriptModel { values: Notifications.recent }
                NotificationCard {
                    id: card
                    required property var modelData
                    notification: modelData
                    width: cards.width
                    focusable: true
                    onActiveFocusChanged: {
                        if (activeFocus) {
                            root.reveal(card);
                        }
                    }
                    onOpened: root.opened()
                }
            }
        }
    }
}
