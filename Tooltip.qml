import QtQuick
import Quickshell

// Small text above a bar element on hover.
PopupWindow {
    id: root
    required property Item anchorItem
    property string text: ""

    anchor.item: anchorItem
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    anchor.margins.top: -8
    color: "transparent"
    implicitWidth: label.width + 20
    implicitHeight: label.implicitHeight + 12
    // It must not take the pointer away from the element that shows it.
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.solidSurface
        border { width: 1; color: Theme.highlight }
        Text {
            id: label
            anchors.centerIn: parent
            width: Math.min(implicitWidth, 400)
            text: root.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
    }
}
