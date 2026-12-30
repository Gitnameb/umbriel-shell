import QtQuick
import Quickshell

// What was copied, in the place of the keys: touching something pastes it. It is managed in the tab of the launcher.
Item {
    id: root
    Text {
        visible: Clipboard.entries.length === 0
        anchors.centerIn: parent
        width: Math.min(parent.width, 300)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: Translations.t.clipboardEmpty
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    GridView {
        id: grid
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        SmoothWheel { list: grid }
        cellWidth: Math.floor(width / Math.max(2, Math.floor(width / 280)))
        cellHeight: 62
        model: ScriptModel { values: Clipboard.entries; objectProp: "id" }
        delegate: Item {
            id: entry
            required property var modelData
            readonly property bool isImage: modelData.kind === "image"
            width: grid.cellWidth
            height: grid.cellHeight
            Rectangle {
                anchors { fill: parent; margins: 3 }
                radius: 12
                color: mouse.pressed ? Theme.raise(Theme.highlight, 1.3) : mouse.containsMouse ? Theme.highlight : Theme.mix(Theme.surface, Theme.highlight, 0.5)
                Image {
                    visible: entry.isImage
                    anchors { fill: parent; margins: 6 }
                    source: visible ? `file://${entry.modelData.path}` : ""
                    sourceSize: Qt.size(0, 100)
                    fillMode: Image.PreserveAspectFit
                    horizontalAlignment: Image.AlignLeft
                    asynchronous: true
                }
                Text {
                    visible: !entry.isImage
                    anchors { fill: parent; leftMargin: 12; rightMargin: pin.visible ? 30 : 12 }
                    verticalAlignment: Text.AlignVCenter
                    text: entry.isImage ? "" : entry.modelData.text.trim().replace(/\s+/g, " ")
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                }
                Glyph {
                    id: pin
                    visible: entry.modelData.pinned ?? false
                    anchors { right: parent.right; top: parent.top; margins: 8 }
                    size: 14
                    name: "pin"
                    color: Theme.mutedText
                }
                MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: ScreenKeyboard.paste(entry.modelData) }
            }
        }
    }
}
