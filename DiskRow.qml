import QtQuick

// A memory or a disk: how much room it has, and what can be done with it.
Rectangle {
    id: root
    required property var disk
    readonly property var texts: Translations.t.disks
    readonly property bool isMounted: disk.path !== ""
    readonly property bool isWorking: Disks.working[disk.id] ?? false
    readonly property string problem: Disks.problems[disk.id] ?? ""
    // What is closed is dimmed, all but the way to open it.
    readonly property real dim: isMounted ? 1 : 0.45
    property bool hasOptions: false
    property bool first: true
    property bool last: true
    signal optionsRequested()

    implicitHeight: words.implicitHeight + (isMounted ? 34 : 20)
    color: Theme.surface
    topLeftRadius: first ? 14 : 4
    topRightRadius: topLeftRadius
    bottomLeftRadius: last ? 14 : 4
    bottomRightRadius: bottomLeftRadius

    Glyph { x: 14; y: 17; size: 20; name: Disks.glyph(root.disk); opacity: root.dim }
    Column {
        id: words
        opacity: root.problem !== "" ? 1 : root.dim
        x: 46
        y: 10
        width: buttons.x - x - 8
        spacing: 1
        Text {
            width: parent.width
            text: Disks.nameOf(root.disk)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
        Text {
            width: parent.width
            text: root.problem || Disks.roomText(root.disk)
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: root.problem !== "" ? Theme.warning : Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 11 }
        }
    }
    Row {
        id: buttons
        anchors { right: parent.right; rightMargin: 8 }
        y: 10
        spacing: 4
        IconButton { visible: root.isMounted; enabled: !root.isWorking; glyph: "folder"; hint: Translations.t.open; onClicked: Disks.open(root.disk) }
        IconButton { visible: !root.isMounted; enabled: !root.isWorking; glyph: "mount"; hint: root.disk.isLocked ? root.texts.unlock : root.texts.mount; onClicked: Disks.mount(root.disk) }
        IconButton {
            visible: root.disk.isExternal && root.isMounted
            enabled: !root.isWorking
            glyph: "eject"
            hint: root.texts.unmount
            quiet: true
            onClicked: Disks.close(root.disk)
        }
        // Here it is all of the memory. In the menu of the bar there is less room.
        IconButton {
            visible: root.hasOptions && root.disk.canTurnOff
            enabled: !root.isWorking
            glyph: "power"
            hint: root.texts.turnOff
            hintDetail: root.texts.turnOffAbout
            quiet: true
            opacity: hovered || activeFocus ? 1 : root.dim
            onClicked: Disks.turnOff(root.disk)
        }
        IconButton {
            visible: root.hasOptions
            opacity: hovered || activeFocus ? 1 : root.dim
            glyph: "gear"
            quiet: true
            onClicked: root.optionsRequested()
        }
    }
    ProgressLine {
        visible: root.isMounted
        anchors { bottom: parent.bottom; bottomMargin: 11 }
        x: 46
        width: parent.width - 60
        height: 5
        progress: root.disk.total > 0 ? 1 - root.disk.free / root.disk.total : 0
    }
}
