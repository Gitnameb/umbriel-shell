import QtQuick
import Quickshell

// Every notification still kept, grouped by application and newest first.
Item {
    id: root
    signal opened()

    readonly property var ended: Notifications.all.filter(a => !Notifications.ongoing.includes(a))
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
    IconButton {
        visible: root.ended.length > 0
        anchors.right: parent.right
        y: -3
        glyph: "broom"
        onClicked: Notifications.dismissAll(root.ended)
    }
    Text {
        visible: Notifications.all.length === 0 && Tasks.keys.length === 0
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
            Caption { visible: Tasks.keys.length > 0; text: Translations.t.tasks }
            Repeater {
                model: ScriptModel { values: Tasks.keys }
                TaskCard {
                    required property string modelData
                    task: modelData
                    width: groups.width
                    onOpened: root.opened()
                    onActiveFocusChanged: {
                        if (activeFocus) {
                            root.reveal(this);
                        }
                    }
                }
            }
            Caption { visible: Tasks.keys.length > 0 && root.ended.length > 0; text: Translations.t.tasksBefore; topPadding: 6 }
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
