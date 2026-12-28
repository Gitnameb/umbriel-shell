import QtQuick
import Quickshell

// Tab of the launcher with what was copied: choosing something puts it back in the clipboard, to paste it.
Item {
    id: root
    signal chosen()
    onVisibleChanged: list.currentIndex = 0

    // The launcher keeps the keyboard and passes these on.
    function move(steps) {
        list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + steps));
    }
    function choose(entry) {
        if (entry) {
            Clipboard.copy(entry.id);
            chosen();
        }
    }
    function chooseCurrent() {
        choose(Clipboard.entries[list.currentIndex]);
    }
    function removeCurrent() {
        if (list.currentIndex in Clipboard.entries) {
            Clipboard.remove([Clipboard.entries[list.currentIndex].id]);
        }
    }

    Text {
        id: title
        x: 8
        height: 28
        verticalAlignment: Text.AlignVCenter
        text: Translations.t.clipboard
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: 17 }
    }
    ShellButton {
        visible: Clipboard.entries.length > 0
        anchors.right: parent.right
        focusable: true
        text: Translations.t.clearAll
        onClicked: Clipboard.remove(Clipboard.entries.map(e => e.id))
    }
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
    ListView {
        id: list
        anchors { top: title.bottom; topMargin: 10; bottom: parent.bottom; left: parent.left; right: parent.right }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        SmoothWheel { list: list }
        spacing: 2
        highlightMoveDuration: 0
        bottomMargin: 8
        model: ScriptModel { values: Clipboard.entries; objectProp: "id" }
        delegate: Rectangle {
            id: entry
            required property var modelData
            required property int index
            readonly property bool isImage: modelData.kind === "image"
            width: ListView.view.width
            height: isImage ? 96 : preview.implicitHeight + 22
            topLeftRadius: index === 0 ? 14 : 4
            topRightRadius: topLeftRadius
            bottomLeftRadius: index === list.count - 1 ? 14 : 4
            bottomRightRadius: bottomLeftRadius
            color: ListView.isCurrentItem || mouse.containsMouse || deleteButton.hovered ? Theme.highlight : Theme.surface

            MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.choose(entry.modelData) }
            Text {
                id: preview
                visible: !entry.isImage
                anchors { left: parent.left; leftMargin: 16; right: deleteButton.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: entry.modelData.text ?? ""
                textFormat: Text.PlainText
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                maximumLineCount: 3
                elide: Text.ElideRight
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            Image {
                visible: entry.isImage
                anchors { left: parent.left; leftMargin: 12; right: deleteButton.left; rightMargin: 8; top: parent.top; bottom: parent.bottom; topMargin: 8; bottomMargin: 8 }
                source: entry.isImage ? `file://${entry.modelData.path}` : ""
                sourceSize: Qt.size(0, 160)
                fillMode: Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
                asynchronous: true
            }
            IconButton {
                id: deleteButton
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                opacity: mouse.containsMouse || hovered || activeFocus ? 1 : 0
                activeFocusOnTab: false
                glyph: "close"
                quiet: true
                onClicked: Clipboard.remove([entry.modelData.id])
            }
        }
    }
}
