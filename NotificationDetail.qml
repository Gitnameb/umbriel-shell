import QtQuick
import Quickshell.Services.Notifications
import Quickshell.Widgets

// One notification with all its text, its image and its buttons. A click does what it is for.
Rectangle {
    id: root
    required property var notification
    readonly property bool hovered: mouse.containsMouse || closeButton.hovered
    // Square, or nearly: a face or an icon, which go small next to the title.
    readonly property bool isPicture: image.implicitWidth > 0 && Math.abs(image.implicitWidth - image.implicitHeight) < 0.1 * image.implicitWidth
    // The title does not say which page it is.
    property bool showsSite: false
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
        Row {
            width: parent.width
            spacing: 12
            // Who writes, or the icon of the page.
            ClippingRectangle {
                visible: picture.status === Image.Ready && picture.source != ""
                width: 40
                height: 40
                radius: 10
                color: "transparent"
                Image { id: picture; anchors.fill: parent; source: root.isPicture && image.status === Image.Ready ? image.source : SiteIcons.path(Notifications.siteOf(root.notification)); sourceSize: Qt.size(80, 80); fillMode: Image.PreserveAspectCrop }
            }
            Column {
                width: parent.width - x
                spacing: 4
                Label { text: [root.showsSite ? Notifications.siteName(root.notification) : "", Notifications.time(root.notification)].filter(t => t).join(" · "); color: Theme.mutedText; font.pixelSize: 11 }
                Label { text: root.notification.summary || (root.showsSite ? "" : Notifications.nameOf(root.notification)); font { pixelSize: 15; weight: Font.DemiBold } }
            }
        }
        Label { text: Notifications.textOf(root.notification); lineHeight: 1.2 }
        // Such as a screenshot.
        ClippingRectangle {
            visible: image.status === Image.Ready && !root.isPicture
            readonly property real scaling: Math.min(1, parent.width / Math.max(1, image.implicitWidth), 180 / Math.max(1, image.implicitHeight))
            width: Math.round(image.implicitWidth * scaling)
            height: Math.round(image.implicitHeight * scaling)
            radius: 8
            color: "transparent"
            Image { id: image; anchors.fill: parent; source: Notifications.imageOf(root.notification); sourceSize: Qt.size(640, 640); asynchronous: true; fillMode: Image.PreserveAspectFit }
        }
        Flow {
            visible: actionList.count > 0
            width: parent.width
            spacing: 6
            topPadding: 4
            Repeater {
                id: actionList
                model: Notifications.actionsOf(root.notification)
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
