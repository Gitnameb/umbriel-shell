import QtQuick

// The memories that are plugged in, and the disks of the computer.
Column {
    id: root
    readonly property var texts: Translations.t.disks
    signal chosen(string id)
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
        required property var disks
        visible: disks.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: group.disks.length
            DiskRow {
                required property int index
                width: root.width
                disk: group.disks[index] ?? group.disks[0]
                first: index === 0
                last: index === group.disks.length - 1
                hasOptions: !disk.isSystem && !disk.isLocked && (!disk.isExternal || !disk.isMine)
                onOptionsRequested: root.chosen(disk.id)
            }
        }
    }
    Heading { visible: Disks.external.length > 0; text: root.texts.plugged }
    Group { disks: Disks.external }
    Heading { visible: Disks.internal.length > 0; text: root.texts.inside }
    Group { disks: Disks.internal }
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
