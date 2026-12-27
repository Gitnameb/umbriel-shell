import QtQuick
import Quickshell.Widgets

// Small image that can be chosen.
Item {
    id: root
    property string source: ""
    property bool chosen: false
    signal clicked()

    implicitHeight: Math.round(width * 9 / 16)
    activeFocusOnTab: true
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())

    ClippingRectangle {
        anchors.fill: parent
        radius: 10
        color: Theme.surface
        Image {
            anchors.fill: parent
            source: root.source
            sourceSize: Qt.size(root.width * 1.5, 0)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Rectangle { anchors.fill: parent; color: Qt.alpha("white", mouse.containsMouse ? 0.12 : 0) }
    }
    Rectangle {
        anchors.fill: parent
        radius: 10
        color: "transparent"
        border { width: root.chosen ? 3 : root.activeFocus ? 2 : 0; color: root.chosen ? Theme.accent : Theme.text }
    }
    Rectangle {
        visible: root.chosen
        anchors { top: parent.top; right: parent.right; margins: 8 }
        width: 20
        height: 20
        radius: 10
        color: Theme.accent
        Glyph { anchors.centerIn: parent; size: 14; name: "check"; color: Theme.background }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
