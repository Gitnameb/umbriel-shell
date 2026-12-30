import QtQuick
import Quickshell

// Tab of the launcher with what was copied: choosing something puts it back in the clipboard, to paste it.
Item {
    id: root
    // Where the line of the launcher is. With 0 there is no line, and only the list fits.
    property real splitAt: 0
    readonly property bool isSplit: splitAt > 0
    readonly property real sideWidth: isSplit ? splitAt - 10 : width
    readonly property var current: Clipboard.entries[list.currentIndex] ?? null
    signal chosen()
    onVisibleChanged: {
        list.currentIndex = 0;
        pointer = null;
    }

    // Only a pointer that moves chooses: not one that was already there, nor the list going by under it with the arrows.
    property var pointer: null
    function hasMoved(place) {
        const moved = pointer !== null && (place.x !== pointer.x || place.y !== pointer.y);
        pointer = place;
        return moved;
    }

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
        // What is pinned is only deleted with its button, which asks for a second click.
        if (current && !current.pinned) {
            Clipboard.remove([current.id]);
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
        visible: Clipboard.entries.some(e => !e.pinned)
        x: root.sideWidth - width
        focusable: true
        text: Translations.t.clearAll
        onClicked: Clipboard.remove(Clipboard.entries.filter(e => !e.pinned).map(e => e.id))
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
        anchors { top: title.bottom; topMargin: 10; bottom: parent.bottom; left: parent.left }
        width: root.sideWidth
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
            readonly property string kind: modelData.kind
            readonly property bool isPointed: mouse.containsMouse || deleteButton.hovered || pinButton.hovered
            readonly property bool pinned: Clipboard.entries[index]?.pinned ?? false
            width: ListView.view.width
            height: 40
            topLeftRadius: index === 0 ? 14 : 4
            topRightRadius: topLeftRadius
            bottomLeftRadius: index === list.count - 1 ? 14 : 4
            bottomRightRadius: bottomLeftRadius
            color: ListView.isCurrentItem || isPointed ? Theme.highlight : Theme.surface

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.choose(entry.modelData)
                function follow() {
                    if (root.hasMoved(mapToItem(root, mouseX, mouseY)) && !pause.running) {
                        pause.start();
                    }
                }
                onEntered: follow()
                onPositionChanged: follow()
                onExited: pause.stop()
            }
            // Not the ones that the pointer only crosses on its way to the other side.
            Timer { id: pause; interval: 120; onTriggered: list.currentIndex = entry.index }
            Glyph {
                visible: entry.kind !== "color" && entry.kind !== "image"
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                name: entry.kind === "link" ? "link" : "align-left"
                color: Theme.mutedText
            }
            Rectangle {
                visible: entry.kind === "color"
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                radius: 6
                color: visible ? entry.modelData.text : "transparent"
                border { width: 1; color: Theme.highlight }
            }
            Image {
                visible: entry.kind === "image"
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                source: visible ? `file://${entry.modelData.path}` : ""
                sourceSize: Qt.size(0, 52)
                fillMode: Image.PreserveAspectCrop
                clip: true
                asynchronous: true
            }
            Text {
                anchors { left: parent.left; leftMargin: 44; right: copiedAt.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                text: entry.kind === "image" ? Translations.t.clip.image : entry.kind === "link" ? entry.modelData.text.replace(/^https?:\/\/(www\.)?/i, "") : entry.modelData.text.replace(/\s+/g, " ")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            Text {
                id: copiedAt
                visible: !entry.isPointed && !entry.pinned
                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                text: Notifications.timeText(new Date(entry.modelData.time * 1000))
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
            Glyph {
                visible: entry.pinned && !pinButton.visible
                anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                name: "pin"
                color: Theme.mutedText
            }
            // With both sides it is in the other one.
            IconButton {
                id: pinButton
                anchors { right: parent.right; rightMargin: entry.pinned ? 6 : 40; verticalCenter: parent.verticalCenter }
                visible: entry.isPointed && !root.isSplit
                activeFocusOnTab: false
                glyph: "pin"
                isChosen: entry.pinned
                quiet: true
                onClicked: Clipboard.togglePin(Clipboard.entries[entry.index])
            }
            IconButton {
                id: deleteButton
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                visible: entry.isPointed && !entry.pinned
                activeFocusOnTab: false
                glyph: "close"
                quiet: true
                onClicked: Clipboard.remove([entry.modelData.id])
            }
        }
    }
    ClipboardDetail {
        visible: root.isSplit && root.current !== null
        x: root.splitAt + 10
        width: parent.width - x
        height: parent.height - 10
        entry: root.current
        onCopied: root.choose(root.current)
        onOpened: root.chosen()
    }
}
