import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notifications of one application. A single one is a plain card; several share one that shows the latest texts and
// opens, on click, to show each of them.
Rectangle {
    id: root
    // Newest first.
    required property var notifications
    property bool expanded: false
    readonly property var latest: notifications[0] ?? null
    readonly property bool several: notifications.length > 1
    readonly property int previewLines: 3
    signal opened()
    signal toggled()
    // An element inside took the keyboard and should be on screen.
    signal focused(Item item)

    implicitHeight: several ? header.height + (expanded ? cards.implicitHeight + 8 : 0) : cards.implicitHeight
    radius: Theme.radius
    color: several ? Theme.surface : "transparent"
    border {
        width: several ? 1 : 0
        color: notifications.some(n => n.urgency === NotificationUrgency.Critical) ? Theme.warning : Theme.highlight
    }

    Rectangle {
        id: header
        readonly property bool hovered: mouse.containsMouse || closeButton.hovered
        visible: root.several
        width: parent.width
        height: Math.max(content.implicitHeight, picture.visible ? 32 : 0) + 24
        radius: root.radius
        color: "transparent"
        border { width: activeFocus ? 2 : 0; color: Theme.accent }
        activeFocusOnTab: true
        onActiveFocusChanged: {
            if (activeFocus) {
                root.focused(header);
            }
        }
        Keys.onDeletePressed: Notifications.dismissAll(root.notifications)
        Keys.onPressed: event => KeyNav.handle(header, event, () => root.toggled())

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => {
                if (event.button === Qt.RightButton) {
                    Notifications.dismissAll(root.notifications);
                } else {
                    root.toggled();
                }
            }
        }
        Image {
            id: picture
            visible: source.toString() !== "" && status !== Image.Error
            x: 12
            y: 12
            width: 32
            height: 32
            sourceSize: Qt.size(64, 64)
            fillMode: Image.PreserveAspectFit
            source: root.latest ? Notifications.appIcon(root.latest) : ""
        }
        Column {
            id: content
            x: picture.visible ? 56 : 14
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - 14
            spacing: 4
            Text {
                width: parent.width - 76
                text: root.latest ? `${root.latest.appName} · ${Notifications.time(root.latest)}` : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
            Repeater {
                model: root.expanded ? [] : root.notifications.slice(0, root.previewLines)
                Row {
                    id: line
                    required property var modelData
                    width: content.width
                    spacing: 6
                    Text {
                        id: summary
                        width: Math.min(implicitWidth, line.width)
                        text: line.modelData.summary
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.text
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSize; bold: true }
                    }
                    Text {
                        width: Math.max(0, line.width - summary.width - line.spacing)
                        text: line.modelData.body.replace(/\s+/g, " ")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.mutedText
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                    }
                }
            }
        }
        Rectangle {
            id: counter
            anchors { top: parent.top; right: parent.right; margins: 8 }
            width: counterRow.implicitWidth + 12
            height: 20
            radius: 10
            color: Theme.highlight
            Row {
                id: counterRow
                anchors.centerIn: parent
                spacing: 2
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.notifications.length
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: 11; weight: Font.DemiBold }
                }
                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 13
                    name: root.expanded ? "chevron-up" : "chevron-down"
                    color: Theme.text
                }
            }
        }
        ShellButton {
            id: closeButton
            visible: header.hovered
            anchors { right: counter.left; rightMargin: 4; verticalCenter: counter.verticalCenter }
            implicitHeight: 24
            padding: 3
            glyph: "close"
            textColor: Theme.mutedText
            onClicked: Notifications.dismissAll(root.notifications)
        }
    }
    Column {
        id: cards
        x: root.several ? 8 : 0
        y: root.several ? header.height : 0
        width: parent.width - 2 * x
        spacing: 6
        Repeater {
            model: ScriptModel { values: root.several && !root.expanded ? [] : root.notifications }
            NotificationCard {
                id: card
                required property var modelData
                notification: modelData
                grouped: root.several
                width: cards.width
                color: root.several ? Theme.background : Theme.surface
                focusable: true
                onActiveFocusChanged: {
                    if (activeFocus) {
                        root.focused(card);
                    }
                }
                onOpened: root.opened()
            }
        }
    }
}
