import QtQuick

// Erases a disk. Its name has to be typed, for nobody to do it without wanting to.
Column {
    id: root
    // As in Disks.qml.
    readonly property var target: Disks.target
    readonly property string action: target?.action ?? ""
    readonly property var texts: Translations.t.disks
    readonly property var disk: action === "part" ? Disks.find(target.disk) : null
    readonly property var drive: action !== "part" && target ? Disks.driveOf(target.drive.id) : null
    readonly property string key: disk?.id ?? drive?.id ?? ""
    readonly property bool isWorking: Disks.working[key] ?? false
    readonly property var lost: action === "part" ? [disk] : action === "whole" && drive ? drive.parts.filter(p => p.disk).map(p => Disks.find(p.disk)) : []
    readonly property real used: lost.reduce((sum, d) => sum + (d ? d.total - d.free : 0), 0)
    // Without a format nothing is seen in it, which is not the same as being empty: the answer comes when it is read.
    readonly property bool looksEmpty: action === "space" || action === "raw" || (action === "whole" && drive?.parts[0]?.state === "blank")
    readonly property bool isWritten: Disks.results[key] === "written"
    readonly property bool asksName: !looksEmpty || isWritten
    // Of the model, without the number of the maker.
    readonly property string oldName: disk ? Disks.nameOf(disk) : drive ? Disks.driveName(drive).split("-")[0] : ""
    property bool boots: true
    // What is carried around has to be read anywhere.
    property string kind: (disk ?? drive)?.isExternal ? "exfat" : "ext4"
    // Each format allows a length.
    readonly property real size: disk?.size ?? (action === "whole" ? drive?.size : target?.part?.size) ?? 0
    readonly property var kinds: [
        { value: "ext4", name: "ext4", about: texts.ext4About, length: 16 },
        { value: "exfat", name: "exFAT", about: texts.exfatAbout, length: 11 },
        { value: "ntfs", name: "NTFS", about: texts.ntfsAbout, length: 32 },
        { value: "vfat", name: "FAT32", about: texts.fatAbout, length: 11 }
    // It cannot be larger than 2 TB.
    ].filter(k => k.value !== "vfat" || size < 2e12)
    property bool wasAsked: false
    readonly property bool isSure: !asksName || confirmation.text.trim().toLowerCase() === oldName.toLowerCase()
    signal gone()
    signal formatted()
    spacing: 10
    readonly property bool isGone: disk === null && drive === null
    onIsGoneChanged: {
        if (isGone && !isWorking) {
            gone();
        }
    }
    Component.onCompleted: Disks.forget(key)
    Connections {
        target: Disks
        function onResultsChanged() {
            if (root.wasAsked && Disks.results[root.key] === "") {
                root.formatted();
            }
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
    component Field: Rectangle {
        property alias text: input.text
        property alias maximumLength: input.maximumLength
        property string hint: ""
        width: parent.width
        height: 38
        radius: 14
        color: Theme.surface
        border { width: 1; color: input.activeFocus ? Theme.accent : Theme.highlight }
        TextInput {
            id: input
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            activeFocusOnTab: true
            readOnly: root.isWorking
            selectByMouse: true
            // As the systems do not take them in a name.
            validator: RegularExpressionValidator { regularExpression: /[^\/\\:*?"<>|]*/ }
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            Text {
                visible: input.text === ""
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                text: parent.parent.hint
                color: Theme.mutedText
                font: input.font
            }
        }
    }
    ListRow {
        width: parent.width
        enabled: false
        isPlain: true
        glyph: root.asksName ? "trash" : "info"
        glyphColor: root.asksName ? Theme.warning : null
        title: root.isWritten ? root.texts.writtenTitle : root.asksName ? root.texts.formatWarning : root.action === "space" ? root.texts.spaceTitle : root.texts.emptyTitle
        status: root.asksName ? "" : root.action === "space" ? root.texts.spaceAbout : root.texts.emptyAbout
        detail: !root.asksName ? "" : root.used > 0 ? root.texts.formatUsed.arg(Translations.size(root.used)) : root.texts.formatUnknown
        detailColor: Theme.warning
    }
    Column {
        width: parent.width
        spacing: 2
        Repeater {
            model: root.kinds
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === root.kinds.length - 1
                enabled: !root.isWorking
                active: root.kind === modelData.value
                title: modelData.name
                status: modelData.about
                endGlyph: active ? "check" : ""
                onClicked: root.kind = modelData.value
            }
        }
    }
    Note { text: root.texts.newName }
    Field { id: newName; maximumLength: root.kinds.find(k => k.value === root.kind).length; hint: root.texts.newName; Component.onCompleted: text = root.disk?.name ?? "" }
    ListRow {
        visible: root.drive !== null && !root.drive.isExternal
        width: parent.width
        title: root.texts.bootTitle
        status: root.texts.bootAbout
        hasSwitch: true
        checked: root.boots
        onClicked: root.boots = !root.boots
    }
    Note { visible: root.asksName; text: root.texts.typeName.arg(root.oldName) }
    Field { id: confirmation; visible: root.asksName }
    PillButton {
        anchors.right: parent.right
        isMain: true
        accent: root.asksName ? Theme.warning : Theme.accent
        enabled: root.isSure && !root.isWorking
        text: root.isWorking ? root.texts.formatting : root.asksName ? root.texts.formatNow : root.texts.prepare
        onClicked: {
            root.wasAsked = true;
            if (root.disk) {
                Disks.format(root.disk, root.kind, newName.text.trim());
            } else {
                Disks.prepare({ action: root.action, drive: root.drive, part: root.target.part }, root.kind, newName.text.trim(), root.boots && !root.drive.isExternal, root.asksName);
            }
        }
    }
    Note { color: Theme.warning; text: Disks.problems[root.key] ?? "" }
}
