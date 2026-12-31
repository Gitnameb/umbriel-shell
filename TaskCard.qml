import QtQuick

// Something that is being done, with how far it is.
Rectangle {
    id: root
    required property string task
    // It can end while the card is still there.
    readonly property var about: Tasks.all[task] ?? null
    readonly property real progress: Math.max(0, Math.min(1, about?.progress ?? 1))
    signal opened()

    implicitHeight: content.implicitHeight + 24
    radius: Theme.radius
    color: mouse.containsMouse ? Theme.highlight : Theme.surface
    border { width: activeFocus ? 2 : 1; color: activeFocus ? Theme.accent : Theme.highlight }
    activeFocusOnTab: true
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.open())
    function open() {
        opened();
        Tasks.open(task);
    }

    component Line: Text {
        visible: text !== ""
        width: parent.width
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.LeftButton) {
                root.open();
            } else {
                // In case its program closed without ending it.
                root.about?.notification?.dismiss();
            }
        }
    }
    NotificationPicture { id: picture; x: 12; y: 12; source: root.about?.icon ?? "" }
    Column {
        id: content
        x: picture.visible ? 56 : 14
        y: 12
        width: parent.width - x - 14
        spacing: 4
        Line { text: root.about?.app ?? ""; font.pixelSize: 11 }
        Item {
            width: parent.width
            height: title.implicitHeight
            Line { id: title; width: parent.width - percent.width - 10; text: root.about?.title ?? ""; color: Theme.text; font.weight: Font.Medium }
            Line { id: percent; anchors.right: parent.right; width: implicitWidth; text: `${Math.round(root.progress * 100)}%`; color: Theme.text }
        }
        ProgressLine { width: parent.width; progress: root.progress }
        Line { text: root.about?.detail ?? "" }
    }
}
