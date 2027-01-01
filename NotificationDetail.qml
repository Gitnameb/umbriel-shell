import QtQuick
import Quickshell.Services.Notifications
import Quickshell.Widgets

// One notification with all its text, its image and its buttons. A click does what it is for.
Rectangle {
    id: root
    required property var notification
    readonly property bool hovered: mouse.containsMouse || closeButton.hovered
    signal opened()
    // One of its buttons was pressed.
    signal leaving()
    signal removed()

    implicitHeight: words.implicitHeight + 26
    radius: 14
    color: Theme.surface
    border {
        width: activeFocus ? 2 : notification.urgency === NotificationUrgency.Critical ? 1 : 0
        color: activeFocus ? Theme.accent : Theme.warning
    }
    activeFocusOnTab: true
    Keys.onDeletePressed: removed()
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.opened())

    component Label: Text {
        visible: text !== ""
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? root.removed() : root.opened()
    }
    Column {
        id: words
        x: 16
        y: 13
        width: parent.width - 32
        spacing: 6
        Label { text: Notifications.time(root.notification); color: Theme.mutedText; font.pixelSize: 11 }
        Label { text: root.notification.summary; font { pixelSize: 15; weight: Font.DemiBold } }
        Label { text: root.notification.body; lineHeight: 1.2 }
        // Such as the picture of who writes, or a screenshot.
        ClippingRectangle {
            visible: image.status === Image.Ready
            readonly property real scaling: Math.min(1, parent.width / Math.max(1, image.implicitWidth), 180 / Math.max(1, image.implicitHeight))
            width: Math.round(image.implicitWidth * scaling)
            height: Math.round(image.implicitHeight * scaling)
            radius: 8
            color: "transparent"
            Image { id: image; anchors.fill: parent; source: root.notification.image; asynchronous: true; fillMode: Image.PreserveAspectFit }
        }
        Flow {
            visible: actionList.count > 0
            width: parent.width
            spacing: 6
            topPadding: 4
            Repeater {
                id: actionList
                model: root.notification.actions.filter(a => a.identifier !== "default")
                PillButton {
                    required property var modelData
                    required property int index
                    height: 32
                    radius: 16
                    isMain: index === 0
                    text: modelData.text
                    onClicked: {
                        root.leaving();
                        modelData.invoke();
                    }
                }
            }
        }
    }
    IconButton {
        id: closeButton
        visible: root.hovered
        anchors { top: parent.top; right: parent.right; margins: 4 }
        activeFocusOnTab: false
        glyph: "close"
        quiet: true
        onClicked: root.removed()
    }
}
