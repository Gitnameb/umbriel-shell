import QtQuick

// What the bars of the disks say, only of what is seen in them.
Flow {
    id: root
    // The room there is: in a narrow one it takes two lines.
    property real maxWidth: 400
    readonly property var texts: Translations.t.disks
    readonly property var parts: [].concat(...Disks.drives.filter(d => !Disks.isSimple(d)).map(d => d.parts))
    readonly property var looks: parts.map(p => Disks.lookOf(p))
    readonly property bool isOnlyBoot: !parts.some(p => p.state === "swap" || p.state === "other")
    width: Math.min(maxWidth, entries.implicitWidth)
    spacing: 12

    component Entry: Row {
        required property var modelData
        spacing: 5
        PartBar { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 11; look: parent.modelData.look; used: parent.modelData.used; tone: look === "plain" ? Theme.mutedText : Theme.accent }
        Text { text: parent.modelData.words; color: Theme.mutedText; font { family: Theme.fontFamily; pixelSize: 11 } }
    }
    readonly property var shown: [
        { look: "open", used: 1, words: texts.keyFull },
        { look: "open", used: 0, words: texts.keyFree },
        { look: "closed", used: 0, words: texts.keyClosed },
        { look: "plain", used: 0, words: isOnlyBoot ? texts.bootPart : texts.keySystem },
        { look: "none", used: 0, words: texts.keyNone }
    ].filter(e => looks.includes(e.look))
    Repeater { model: root.shown; Entry {} }
    // Only to measure them in one line.
    Row {
        id: entries
        visible: false
        spacing: root.spacing
        Repeater { model: root.shown; Entry {} }
    }
}
