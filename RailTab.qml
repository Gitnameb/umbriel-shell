import QtQuick
import Quickshell

// Tab in the vertical rail of the launcher, with an optional count.
Rectangle {
    id: root
    property string glyph: ""
    property string name: ""
    property string shortcut: ""
    property int count: 0
    property bool active: false
    signal clicked()

    width: 40
    height: 40
    radius: 12
    color: active || mouse.containsMouse ? Theme.highlight : "transparent"
    border { width: activeFocus ? 2 : 0; color: Theme.accent }
    activeFocusOnTab: true
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())

    Glyph {
        anchors.centerIn: parent
        size: 20
        name: root.glyph
        color: root.active ? Theme.accentText : Theme.text
    }
    Rectangle {
        visible: root.count > 0
        anchors { top: parent.top; right: parent.right; margins: 1 }
        width: Math.max(height, number.implicitWidth + 8)
        height: 16
        radius: 8
        color: Theme.accent
        Text {
            id: number
            anchors.centerIn: parent
            text: root.count
            color: Theme.background
            font { family: Theme.fontFamily; pixelSize: 10; weight: Font.Bold }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
    Tooltip {
        anchorItem: root
        anchor { edges: Edges.Right; gravity: Edges.Right; margins { top: 0; bottom: 0; right: -8 } }
        visible: mouse.containsMouse && !root.active
        text: root.name
        shortcut: root.shortcut
    }
}
