import QtQuick

// A memory or a disk: how much room it has, and what can be done with it.
Rectangle {
    id: root
    required property var disk
    readonly property var texts: Translations.t.disks
    readonly property bool isMounted: disk.path !== ""
    readonly property bool isWorking: Disks.working[disk.id] ?? false
    readonly property string problem: Disks.problems[disk.id] ?? ""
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

    Glyph { x: 14; y: 17; size: 20; name: Disks.glyph(root.disk) }
    Column {
        id: words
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
        IconButton { visible: root.isMounted; enabled: !root.isWorking; glyph: "folder"; onClicked: Disks.open(root.disk) }
        PillButton {
            visible: !root.isMounted
            anchors.verticalCenter: parent.verticalCenter
            enabled: !root.isWorking
            width: implicitTextWidth + 24
            height: 30
            radius: 15
            color: Theme.raise(Theme.highlight, isUnder ? 1.6 : 1.3)
            text: root.disk.isLocked ? root.texts.unlock : root.texts.mount
            onClicked: Disks.mount(root.disk)
        }
        IconButton {
            visible: root.disk.isExternal && root.isMounted
            enabled: !root.isWorking
            glyph: "eject"
            quiet: true
            onClicked: Disks.eject(root.disk)
        }
        IconButton {
            visible: root.hasOptions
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
