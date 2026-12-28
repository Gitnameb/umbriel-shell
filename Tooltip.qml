import QtQuick
import Quickshell

// Small text next to a bar element on hover.
PopupWindow {
    id: root
    required property Item anchorItem
    property string text: ""
    // The keys that do the same, dimmed after the text.
    property string shortcut: ""
    // Something else about it, dimmed too.
    property string detail: ""

    anchor.item: anchorItem
    anchor.edges: Settings.barIsOnTop ? Edges.Bottom : Edges.Top
    anchor.gravity: Settings.barIsOnTop ? Edges.Bottom : Edges.Top
    anchor.margins.top: Settings.barIsOnTop ? 0 : -8
    anchor.margins.bottom: Settings.barIsOnTop ? -8 : 0
    color: "transparent"
    implicitWidth: row.width + 20
    implicitHeight: row.height + 12
    onVisibleChanged: {
        if (visible) {
            Shortcuts.read();
        }
    }
    // It must not take the pointer away from the element that shows it.
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.solidSurface
        border { width: 1; color: Theme.highlight }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10
            Text {
                visible: text !== ""
                width: Math.min(implicitWidth, 400)
                text: root.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            Text {
                visible: text !== ""
                text: root.shortcut
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            Text {
                visible: text !== ""
                text: root.detail
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
        }
    }
}
