import QtQuick
import Quickshell

// Every notification still kept, grouped by application and newest first.
Item {
    id: root
    signal opened()

    // Groups showing all their notifications. They close with the list.
    property var expanded: []
    onVisibleChanged: expanded = []

    function reveal(item) {
        const y = item.mapToItem(groups, 0, 0).y;
        list.contentY = Math.max(0, Math.min(Math.max(list.contentY, y + item.height - list.height), y));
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
        onClicked: Notifications.dismissAll(Notifications.all)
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
        contentHeight: groups.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        SmoothWheel { list: list }
        Column {
            id: groups
            width: parent.width
            spacing: 6
            bottomPadding: 6
            Repeater {
                model: ScriptModel { values: Object.keys(Notifications.byApp) }
                NotificationGroup {
                    required property string modelData
                    notifications: Notifications.byApp[modelData] ?? []
                    expanded: root.expanded.includes(modelData)
                    width: groups.width
                    onToggled: root.expanded = expanded ? root.expanded.filter(k => k !== modelData) : [...root.expanded, modelData]
                    onFocused: item => root.reveal(item)
                    onOpened: root.opened()
                }
            }
        }
    }
}
