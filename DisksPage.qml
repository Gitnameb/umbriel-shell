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
