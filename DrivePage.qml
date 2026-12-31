import QtQuick

// The options of a real disk.
Column {
    id: root
    property string driveId: ""
    readonly property var texts: Translations.t.disks
    readonly property var drive: Disks.driveOf(driveId)
    signal gone()
    signal prepareRequested(var target)
    spacing: 10
    onDriveChanged: {
        if (!drive) {
            gone();
        }
    }
    ListRow {
        visible: Disks.healthText(root.drive) !== ""
        width: parent.width
        enabled: false
        isPlain: true
        glyph: "gauge"
        glyphColor: root.drive?.health === "bad" ? Theme.warning : null
        title: root.texts.health
        status: Disks.healthText(root.drive)
    }
    ListRow {
        visible: root.drive !== null && !root.drive.isSystem && root.drive.parts[0]?.state !== "blank"
        width: parent.width
        glyph: "trash"
        title: root.texts.startOver
        status: root.texts.startOverAbout
        endGlyph: "chevron-right"
        onClicked: root.prepareRequested({ action: "whole", drive: root.drive, part: null })
    }
}
