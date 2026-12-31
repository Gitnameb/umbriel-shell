import QtQuick

// One of the programs that open when the session starts.
Column {
    id: root
    property string entryId: ""
    readonly property var entry: Autostart.find(entryId) ?? {}
    readonly property var texts: Translations.t.autostart
    readonly property var delays: [0, 5, 10, 30, 60]
    signal removed()
    spacing: 10

    Rectangle {
        visible: Autostart.hasFailed(root.entry) ?? false
        width: parent.width
        height: why.height + 24
        radius: 14
        color: Theme.surface
        Column {
            id: why
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 4
            component Line: Text {
                width: parent.width
                wrapMode: Text.Wrap
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            Line { color: Theme.warning; text: Autostart.status(root.entry) }
            Line {
                text: root.entry.state === "missing" ? root.texts.missingAbout
                    : root.entry.when > 0 ? root.texts.failedAbout.arg(EventWords.capital(Qt.locale().toString(new Date(1000 * root.entry.when), "dddd d, HH:mm"))) : root.texts.failedNever
            }
        }
    }
    Column {
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            enabled: root.entry.on && root.entry.state !== "missing"
            glyph: "restart"
            title: root.texts.tryNow
            status: root.entry.state === "running" ? root.texts.tryAgain : ""
            onClicked: Autostart.run(["try", root.entryId])
        }
        // A click goes to the next one.
        ListRow {
            readonly property int delay: root.entry.delay ?? 0
            width: parent.width
            first: false
            last: !remove.visible
            glyph: "clock"
            title: root.texts.delay
            status: root.texts.delayAbout
            endText: delay > 0 ? `${delay} s` : root.texts.noDelay
            onClicked: Autostart.setDelay(root.entry, root.delays.find(d => d > delay) ?? 0)
        }
        ListRow {
            id: remove
            visible: root.entry.canRemove ?? false
            width: parent.width
            first: false
            glyph: "trash"
            title: root.texts.remove
            onClicked: {
                Autostart.remove(root.entry);
                root.removed();
            }
        }
    }
}
