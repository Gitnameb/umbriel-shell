import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Card for one notification, both as a popup and in the list.
Rectangle {
    id: root
    required property var notification
    readonly property bool critical: notification.urgency === NotificationUrgency.Critical
    readonly property bool hovered: mouse.containsMouse || closeButton.hovered
    // On its own, without a panel behind.
    property bool floating: false
    // Inside a group, which already shows the application.
    property bool grouped: false
    readonly property string imageSource: notification.image || (grouped ? "" : Notifications.appIcon(notification))
    // Whether Tab and the arrow keys can reach it.
    property bool focusable: false
    signal opened()

    function open() {
        opened();
        Notifications.activate(notification);
    }

    implicitHeight: Math.max(content.implicitHeight, picture.visible ? 32 : 0) + 24
    radius: Theme.radius
    layer.enabled: floating && Appearance.opacity < Appearance.faint
    readonly property bool hasPlainBorder: activeFocus || critical || !floating
    // Over the shadow of the text, which would also fall on it.
    layer.effect: TextShadow {
        PanelBorder { visible: !root.hasPlainBorder; radius: root.radius }
    }
    PanelBorder { visible: !root.hasPlainBorder && !root.layer.enabled; radius: root.radius }
    color: floating ? Theme.panel : Theme.surface
    border { width: activeFocus ? 2 : hasPlainBorder ? 1 : Theme.panelBorderWidth; color: activeFocus ? Theme.accent : critical ? Theme.warning : floating ? Theme.panelBorder : Theme.highlight }
    activeFocusOnTab: focusable
    Keys.onDeletePressed: notification.dismiss()
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.open())

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton) {
                root.notification.dismiss();
            } else {
                root.open();
            }
        }
    }
    Image {
        id: picture
        visible: root.imageSource !== "" && status !== Image.Error
        x: 12
        y: 12
        width: 32
        height: 32
        sourceSize: Qt.size(64, 64)
        fillMode: Image.PreserveAspectFit
        source: root.imageSource
    }
    Column {
        id: content
        x: picture.visible ? 56 : 14
        y: 12
        width: parent.width - x - 14
        spacing: 4
        Text {
            width: parent.width - 22
            text: [root.grouped ? "" : root.notification.appName, Notifications.time(root.notification)].filter(t => t).join(" · ")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 11 }
        }
        Text {
            visible: text !== ""
            width: parent.width
            text: root.notification.summary
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize; bold: true }
        }
        Text {
            visible: text !== ""
            width: parent.width
            text: root.notification.body
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 6
            elide: Text.ElideRight
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
        Flow {
            visible: actionList.count > 0
            width: parent.width
            spacing: 6
            Repeater {
                id: actionList
                model: root.notification.actions.filter(a => a.identifier !== "default")
                ShellButton {
                    required property var modelData
                    text: modelData.text
                    textColor: Theme.accent
                    onClicked: {
                        root.opened();
                        modelData.invoke();
                    }
                }
            }
        }
    }
    ShellButton {
        id: closeButton
        visible: root.hovered
        anchors { top: parent.top; right: parent.right; margins: 5 }
        implicitHeight: 24
        padding: 3
        glyph: "close"
        textColor: Theme.mutedText
        onClicked: root.notification.dismiss()
    }
}
