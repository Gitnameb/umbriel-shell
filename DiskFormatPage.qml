import QtQuick

// Erases a disk. Its name has to be typed, for nobody to do it without wanting to.
Column {
    id: root
    property string diskId: ""
    readonly property var texts: Translations.t.disks
    readonly property var disk: Disks.find(diskId)
    readonly property bool isWorking: Disks.working[diskId] ?? false
    readonly property string oldName: Disks.nameOf(disk)
    readonly property real used: disk ? disk.total - disk.free : 0
    property string kind: "ext4"
    // Each format allows a length.
    readonly property var kinds: [
        { value: "ext4", name: "ext4", about: texts.ext4About, length: 16 },
        { value: "exfat", name: "exFAT", about: texts.exfatAbout, length: 11 },
        { value: "ntfs", name: "NTFS", about: texts.ntfsAbout, length: 32 }
    ]
    property bool wasAsked: false
    readonly property bool isSure: confirmation.text.trim() === oldName
    signal gone()
    signal formatted()
    spacing: 10
    onDiskChanged: {
        if (!disk) {
            gone();
        }
    }
    Connections {
        target: Disks
        function onResultsChanged() {
            if (root.wasAsked && Disks.results[root.diskId] === "") {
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
        glyph: "trash"
        glyphColor: Theme.warning
        title: root.texts.formatWarning
        detail: root.used > 0 ? root.texts.formatUsed.arg(Translations.size(root.used)) : root.texts.formatUnknown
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
    Note { text: root.texts.typeName.arg(root.oldName) }
    Field { id: confirmation }
    PillButton {
        anchors.right: parent.right
        isMain: true
        accent: Theme.warning
        enabled: root.isSure && !root.isWorking
        text: root.isWorking ? root.texts.formatting : root.texts.formatNow
        onClicked: {
            root.wasAsked = true;
            Disks.format(root.disk, root.kind, newName.text.trim());
        }
    }
    Note { color: Theme.warning; text: Disks.problems[root.diskId] ?? "" }
}
