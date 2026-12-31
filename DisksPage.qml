import QtQuick

// The memories that are plugged in, and the disks of the computer.
Column {
    id: root
    readonly property var texts: Translations.t.disks
    signal chosen(string id)
    signal driveChosen(string id)
    signal prepareRequested(var target)
    spacing: 10
    Component.onCompleted: Disks.refresh()

    component Heading: Text {
        x: 4
        text: ""
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    component Group: Column {
        id: group
        required property bool isExternal
        readonly property var drives: Disks.drives.filter(d => d.isExternal === isExternal)
        // Those that are not in a disk of their own, as the ones of LVM.
        readonly property var loose: Disks.all.filter(d => d.isExternal === isExternal && !Disks.drives.some(o => o.parts.some(p => p.disk === d.id)))
        readonly property var rows: [...drives.map(d => Disks.isSimple(d) ? { disk: d.parts[0].disk } : { drive: d }), ...loose.map(d => ({ disk: d.id }))]
        visible: rows.length > 0
        width: parent.width
        spacing: 6
        Heading { text: group.isExternal ? root.texts.plugged : root.texts.inside }
        Repeater {
            model: group.rows.length
            Loader {
                id: loader
                required property int index
                readonly property var row: group.rows[index] ?? {}
                readonly property var disk: row.disk ? Disks.find(row.disk) : null
                width: root.width
                sourceComponent: disk ? diskComponent : row.drive ? driveComponent : null
                Component {
                    id: diskComponent
                    DiskRow {
                        disk: loader.disk
                        hasOptions: !disk.isSystem && !disk.isLocked
                        onOptionsRequested: root.chosen(disk.id)
                    }
                }
                Component {
                    id: driveComponent
                    DriveCard {
                        drive: loader.row.drive
                        onDiskChosen: id => root.chosen(id)
                        onDriveChosen: id => root.driveChosen(id)
                        onPrepareRequested: target => root.prepareRequested(target)
                    }
                }
            }
        }
    }
    Group { isExternal: true }
    Group { isExternal: false }
    // What the bars say, only of what is seen in them.
    Flow {
        readonly property var looks: [].concat(...Disks.drives.filter(d => !Disks.isSimple(d)).map(d => d.parts.map(p => Disks.lookOf(p))))
        x: 6
        width: parent.width - 12
        spacing: 14
        visible: looks.length > 0
        Repeater {
            model: [
                { look: "open", used: 1, words: root.texts.keyFull },
                { look: "open", used: 0, words: root.texts.keyFree },
                { look: "closed", used: 0, words: root.texts.keyClosed },
                { look: "none", used: 0, words: root.texts.keyNone }
            ]
            Row {
                required property var modelData
                visible: parent.looks.includes(modelData.look)
                spacing: 6
                PartBar { anchors.verticalCenter: parent.verticalCenter; width: 18; look: parent.modelData.look; used: parent.modelData.used }
                Text { text: parent.modelData.words; color: Theme.mutedText; font { family: Theme.fontFamily; pixelSize: 11 } }
            }
        }
    }
    Column {
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            title: root.texts.mounts
            status: root.texts.mountsAbout
            hasSwitch: true
            checked: Settings.mountsDisks
            onClicked: Settings.mountsDisks = !Settings.mountsDisks
        }
        ListRow {
            width: parent.width
            first: false
            title: root.texts.tells
            hasSwitch: true
            checked: Settings.tellsDisks
            onClicked: Settings.tellsDisks = !Settings.tellsDisks
        }
    }
}
