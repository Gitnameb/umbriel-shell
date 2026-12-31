import QtQuick

// A real disk, with its parts to scale: what is full, what is free, and what no part uses.
Rectangle {
    id: root
    required property var drive
    readonly property var texts: Translations.t.disks
    readonly property var parts: drive.parts
    readonly property bool isWorking: Disks.working[drive.id] ?? false
    signal diskChosen(string id)
    signal driveChosen(string id)
    signal prepareRequested(var target)

    implicitHeight: list.y + list.height + 4
    radius: 14
    color: Theme.surface

    component Line: Text {
        width: parent.width
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: 11 }
    }
    Glyph { x: 14; y: 17; size: 20; name: Disks.glyphOfDrive(root.drive) }
    Column {
        x: 46
        y: 10
        width: parent.width - 96
        spacing: 1
        Line { text: Disks.driveName(root.drive); color: Theme.text; font { pixelSize: Theme.fontSize; weight: Font.DemiBold } }
        Line { text: [Translations.size(root.drive.size), root.parts[0]?.state === "blank" ? root.texts.noFormat : "", root.drive.health === "bad" ? root.texts.healthBad : ""].filter(t => t !== "").join(" · "); color: root.drive.health === "bad" ? Theme.warning : Theme.mutedText }
    }
    IconButton {
        anchors { right: parent.right; rightMargin: 8 }
        y: 9
        glyph: "gear"
        quiet: true
        visible: (!root.drive.isSystem && root.parts[0]?.state !== "blank") || root.drive.health !== ""
        onClicked: root.driveChosen(root.drive.id)
    }
    Row {
        id: bar
        x: 14
        y: 54
        width: parent.width - 28
        spacing: 2
        // The small ones are drawn a bit larger, or they would not be seen.
        readonly property var widths: {
            const room = width - spacing * (root.parts.length - 1);
            const total = root.parts.reduce((sum, p) => sum + p.size, 0);
            const wanted = root.parts.map(p => Math.max(8, room * p.size / total));
            const extra = wanted.reduce((sum, w) => sum + w, 0) - room;
            const wide = wanted.filter(w => w > 40).reduce((sum, w) => sum + w, 0);
            return wanted.map(w => w > 40 ? w - extra * w / wide : w);
        }
        Repeater {
            model: root.parts.length
            Rectangle {
                required property int index
                readonly property var part: root.parts[index] ?? {}
                readonly property bool isEmpty: ["free", "blank", "raw"].includes(part.state)
                width: Math.max(1, bar.widths[index] ?? 1)
                height: 10
                radius: 3
                color: isEmpty ? "transparent" : part.state === "disk" ? Qt.alpha(Theme.accent, 0.35) : Theme.mutedText
                border { width: isEmpty ? 1 : 0; color: Theme.mutedText }
                Rectangle { visible: parent.part.used > 0; width: Math.max(3, parent.width * parent.part.used); height: 10; radius: 3; color: Theme.accent }
            }
        }
    }
    Column {
        id: list
        y: 70
        width: parent.width
        Repeater {
            model: root.parts.length
            Item {
                id: row
                required property int index
                readonly property var part: root.parts[index] ?? {}
                readonly property var disk: part.disk ? Disks.find(part.disk) : null
                readonly property bool isMounted: (disk?.path ?? "") !== ""
                readonly property bool isDim: ["boot", "swap", "other"].includes(part.state)
                readonly property string problem: disk ? Disks.problems[disk.id] ?? "" : ""
                width: list.width
                height: Math.max(48, words.implicitHeight + 16)
                Glyph {
                    x: 15
                    anchors.verticalCenter: parent.verticalCenter
                    size: 18
                    color: row.isDim ? Theme.mutedText : Theme.text
                    name: row.disk ? (row.disk.isLocked ? "lock" : row.disk.isSystem ? "computer" : "partition") : ({ boot: "power", swap: "memory", other: "info", raw: "partition" })[row.part.state] ?? "plus"
                }
                Column {
                    id: words
                    x: 46
                    anchors.verticalCenter: parent.verticalCenter
                    width: buttons.x - x - 8
                    spacing: 1
                    Line {
                        text: row.disk ? Disks.nameOf(row.disk) : ({ boot: root.texts.bootPart, swap: root.texts.swapPart, other: root.texts.otherPart, raw: root.texts.rawPart, blank: root.texts.blankPart })[row.part.state] ?? root.texts.freePart
                        color: row.isDim ? Theme.mutedText : Theme.text
                        font.pixelSize: Theme.fontSize
                    }
                    Line {
                        wrapMode: Text.Wrap
                        text: row.problem || (row.disk ? Disks.roomText(row.disk) : Translations.size(row.part.size ?? 0) + ({ boot: ` · ${root.texts.bootPartAbout}`, other: ` · ${row.part.kind}`, blank: ` · ${root.texts.blankPartAbout}` }[row.part.state] ?? ""))
                        color: row.problem !== "" ? Theme.warning : Theme.mutedText
                    }
                }
                Row {
                    id: buttons
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    PillButton {
                        readonly property bool isNew: ["free", "blank", "raw"].includes(row.part.state)
                        visible: row.disk !== null || (isNew && (row.part.canUse ?? true))
                        enabled: !root.isWorking && !(Disks.working[row.part.disk] ?? false)
                        anchors.verticalCenter: parent.verticalCenter
                        width: implicitTextWidth + 24
                        height: 30
                        radius: 15
                        isMain: row.part.state === "blank"
                        color: Theme.raise(isMain ? Theme.accent : Theme.highlight, isUnder ? (isMain ? 1.1 : 1.6) : isMain ? 1 : 1.3)
                        text: !row.disk ? (row.part.state === "free" ? root.texts.use : root.texts.prepare) : row.isMounted ? Translations.t.open : row.disk.isLocked ? root.texts.unlock : root.texts.mount
                        onClicked: {
                            if (!row.disk) {
                                root.prepareRequested({ action: ({ free: "space", blank: "whole", raw: "raw" })[row.part.state], drive: root.drive, part: row.part });
                            } else if (row.isMounted) {
                                Disks.open(row.disk);
                            } else {
                                Disks.mount(row.disk);
                            }
                        }
                    }
                    IconButton { visible: row.disk?.isExternal ?? false; glyph: "eject"; quiet: true; onClicked: Disks.eject(row.disk) }
                    IconButton { visible: row.disk !== null && !row.disk.isSystem && !row.disk.isLocked; glyph: "gear"; quiet: true; onClicked: root.diskChosen(row.disk.id) }
                }
            }
        }
    }
}
