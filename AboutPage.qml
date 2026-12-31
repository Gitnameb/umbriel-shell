import QtQuick
import Quickshell.Io

// What this desktop is made of.
Column {
    id: root
    signal updatesRequested()
    // The text that comes with the version, such as v1.1.0-8-g4fcf6d6e.
    property string version: ""
    spacing: 8

    Process {
        running: root.visible && root.version === ""
        command: ["umbriel", "--version"]
        stdout: StdioCollector { onStreamFinished: root.version = text.trim().replace(/^umbriel /, "") }
    }
    Column {
        width: parent.width
        topPadding: 16
        spacing: 6
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: Distro.logo
            sourceSize: Qt.size(56, 56)
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "umbriel-edit"
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: 18; weight: Font.DemiBold }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.version
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 12 }
        }
    }
    ListRow {
        readonly property bool isPending: Updates.count > 0 && !Updates.isBusy
        width: parent.width
        glyph: Updates.wasChecked && Updates.count === 0 && !Updates.isBusy ? "check" : "restart"
        title: Updates.isBusy ? Translations.t.updates.updating : Updates.wasChecked && Updates.count === 0 ? Translations.t.updates.upToDate : Translations.t.updates.name
        status: isPending ? "" : Updates.isBusy ? Updates.stepText : Updates.checkedText
        detail: isPending ? Updates.summary : ""
        detailColor: Theme.accentText
        endGlyph: "chevron-right"
        onClicked: root.updatesRequested()
    }
    Hint { width: parent.width; height: 80; text: Translations.t.aboutText }
}
