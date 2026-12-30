import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// The other side of the clipboard tab: what is chosen in the list, whole, and what can be done with it.
Item {
    id: root
    property var entry: null
    readonly property string kind: entry?.kind ?? ""
    // Nothing is read while the tab is not in view.
    readonly property string path: visible && entry ? entry.path : ""
    readonly property string content: kind === "image" || path === "" ? "" : file.text().trim()
    // More than this is never read here, and it would be slow to lay out.
    readonly property int maxShown: 20000
    signal copied()
    signal opened()
    onPathChanged: {
        scroller.contentY = 0;
        saver.result = "";
    }

    function press(action) {
        if (action === "copy") {
            copied();
        } else if (action === "open") {
            Quickshell.execDetached(["xdg-open", kind === "link" ? content : path]);
            opened();
        } else if (action === "save") {
            saver.running = true;
        } else {
            Clipboard.remove([entry.id]);
        }
    }

    FileView { id: file; path: root.kind === "image" ? "" : root.path; blockLoading: true }
    Process {
        id: saver
        property string result: ""
        command: ["python3", Clipboard.script, "save", root.entry?.id ?? ""]
        onExited: code => result = code === 0 ? "saved" : "notSaved"
    }

    component Label: Text {
        textFormat: Text.PlainText
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    Label {
        x: 8
        height: 28
        verticalAlignment: Text.AlignVCenter
        text: Translations.t.clip[root.kind] ?? ""
        font.weight: Font.DemiBold
    }
    IconButton {
        id: pinButton
        anchors.right: parent.right
        y: -3
        glyph: "pin"
        isChosen: root.entry?.pinned ?? false
        onClicked: Clipboard.togglePin(root.entry)
    }
    Label {
        anchors { right: pinButton.left; rightMargin: 8 }
        height: 28
        verticalAlignment: Text.AlignVCenter
        text: root.kind === "image" ? root.entry.size.join(" × ")
            : root.kind === "text" ? Translations.t.clip.words(root.content.split(/\s+/).filter(word => word).length) : ""
        color: Theme.mutedText
        font.pixelSize: 11
    }
    Rectangle {
        id: card
        anchors { top: parent.top; topMargin: 38; bottom: buttons.top; bottomMargin: 8; left: parent.left; right: parent.right }
        radius: 14
        color: Theme.surface

        ScrollColumn {
            id: scroller
            visible: root.kind === "text"
            x: 16
            y: 14
            width: parent.width - 32
            maxHeight: parent.height - 28
            Label {
                width: parent.width
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                lineHeight: 1.25
                text: root.kind !== "text" ? "" : root.content.length > root.maxShown ? `${root.content.slice(0, root.maxShown)}…` : root.content
            }
        }
        Column {
            visible: root.kind === "link"
            anchors.centerIn: parent
            width: parent.width - 48
            spacing: 8
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; size: 44; name: "globe" }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                // The real site: what is before an @ is only a user name, which can pose as another site.
                text: root.kind === "link" ? root.content.replace(/^https?:\/\//i, "").split(/[/?#\\]/)[0].replace(/^.*@/, "").replace(/^www\./i, "") : ""
                font { pixelSize: 18; weight: Font.DemiBold }
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 8
                elide: Text.ElideRight
                text: root.kind === "link" ? root.content : ""
                color: Theme.mutedText
            }
        }
        ClippingRectangle {
            id: frame
            readonly property var size: root.kind === "image" ? root.entry.size : [1, 1]
            readonly property real scaling: Math.min(1, (card.width - 20) / size[0], (card.height - 20) / size[1])
            visible: root.kind === "image"
            anchors.centerIn: parent
            width: Math.round(size[0] * scaling)
            height: Math.round(size[1] * scaling)
            radius: Math.min(8, width / 4, height / 4)
            color: "transparent"
            Image {
                anchors.fill: parent
                source: root.kind === "image" && root.path ? `file://${root.path}` : ""
                sourceSize: Qt.size(frame.width, frame.height)
                asynchronous: true
                cache: false
            }
        }
        Column {
            visible: root.kind === "color"
            anchors.centerIn: parent
            spacing: 14
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 150
                height: 150
                radius: 28
                color: root.kind === "color" ? root.entry.text : "transparent"
                border { width: 1; color: Theme.highlight }
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.kind === "color" ? root.entry.text : ""
                font { pixelSize: 18; weight: Font.DemiBold }
            }
        }
    }
    Row {
        id: buttons
        readonly property var actions: ({ text: ["copy", "save", "remove"], link: ["copy", "open", "remove"], image: ["copy", "open", "save", "remove"] })[root.kind] ?? ["copy", "remove"]
        readonly property var labels: Object.assign({}, Translations.t.clip, { open: Translations.t.open, save: Translations.t.clip[saver.result || "save"] })
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: 2
        Repeater {
            model: buttons.actions
            PageButton {
                id: button
                required property string modelData
                width: (buttons.width - buttons.spacing * (buttons.actions.length - 1)) / buttons.actions.length
                glyph: modelData === "remove" ? "trash" : modelData === "save" && saver.result === "saved" ? "check" : modelData
                label: buttons.labels[modelData]
                dangerous: modelData === "remove" && (root.entry?.pinned ?? false)
                onClicked: root.press(modelData)
                // The second click has to be for the same thing.
                Connections {
                    target: root
                    function onPathChanged() { button.armed = false; }
                }
            }
        }
    }
}
