import QtQuick

// The options of a disk.
Column {
    id: root
    property string diskId: ""
    readonly property var texts: Translations.t.disks
    readonly property var disk: Disks.find(diskId)
    readonly property bool isMounted: (disk?.path ?? "") !== ""
    readonly property bool isWorking: Disks.working[diskId] ?? false
    readonly property string boot: disk?.boot ?? ""
    signal gone()
    signal formatRequested()
    spacing: 10
    onDiskChanged: {
        if (!disk) {
            gone();
        }
    }

    component Note: Text {
        x: 4
        width: parent.width - 8
        visible: text !== ""
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: 12 }
    }
    ListRow {
        width: parent.width
        enabled: false
        isPlain: true
        glyph: Disks.glyph(root.disk)
        title: root.isMounted ? root.disk.path : root.texts.notMounted
        status: root.disk ? `${root.disk.kind} · ${Translations.size(root.disk.size)}` : ""
    }
    Note { visible: text !== ""; color: Theme.warning; text: Disks.problems[root.diskId] ?? "" }
    ListRow {
        visible: root.disk !== null && !root.disk.isExternal && root.disk.canBoot
        width: parent.width
        enabled: root.boot !== "theirs" && !root.isWorking
        glyph: "power"
        title: root.texts.bootTitle
        status: root.boot === "theirs" ? root.texts.bootTheirs : root.texts.bootAbout
        hasSwitch: true
        checked: root.boot !== ""
        onClicked: Disks.setBoot(root.disk, root.boot === "")
    }
    // Those of Linux keep who owns each file.
    ListRow {
        visible: root.isMounted && !root.disk.isMine && !root.disk.isReadOnly && !root.disk.hasSystem
        width: parent.width
        enabled: !root.isWorking
        glyph: "pencil"
        title: root.texts.own
        status: root.texts.ownAbout
        onClicked: Disks.own(root.disk)
    }
    Note { text: root.isMounted && root.disk.isReadOnly ? (root.disk.kind === "ntfs" ? root.texts.readOnlyWindows : root.texts.readOnlyAbout) : root.isMounted && !root.disk.isMine && root.disk.hasSystem ? root.texts.ofAnother : "" }
    ListRow {
        width: parent.width
        enabled: !root.isWorking
        glyph: root.isMounted ? "eject" : "disk"
        title: root.isMounted ? root.texts.unmount : root.texts.mount
        onClicked: root.isMounted ? Disks.unmount(root.disk) : Disks.mount(root.disk)
    }
    ListRow {
        visible: root.disk?.canTurnOff ?? false
        width: parent.width
        enabled: !root.isWorking
        glyph: "power"
        title: root.texts.turnOff
        status: root.texts.turnOffAbout
        onClicked: Disks.turnOff(root.disk)
    }
    ListRow {
        visible: root.disk !== null && root.disk.canBoot && !root.disk.isSystem
        width: parent.width
        enabled: !root.isWorking
        glyph: "trash"
        title: root.texts.format
        status: root.texts.formatAbout
        endGlyph: "chevron-right"
        onClicked: root.formatRequested()
    }
}
