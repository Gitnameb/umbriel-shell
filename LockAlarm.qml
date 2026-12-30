import QtQuick
import Quickshell
import Quickshell.Io

// The alarm that rings, over the lock screen: it can be stopped without the password.
Rectangle {
    id: root
    readonly property var alarm: {
        try {
            return JSON.parse(file.text() || "{}");
        } catch (error) {
            return {};
        }
    }
    readonly property bool isRinging: "title" in alarm
    function answer(order) {
        Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "clock", order]);
    }
    visible: isRinging
    width: Math.max(300, content.implicitWidth + 48)
    height: content.implicitHeight + 32
    radius: 26
    color: Qt.alpha(Theme.background, 0.75)
    Column {
        id: content
        anchors.centerIn: parent
        spacing: 14
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Glyph { anchors.verticalCenter: parent.verticalCenter; name: "clock"; size: 20; color: Theme.text }
            Text {
                text: root.alarm.title ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 420)
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: 17; weight: Font.DemiBold }
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            PillButton { visible: text !== ""; text: root.alarm.snooze ?? ""; onClicked: root.answer("snooze") }
            PillButton { isMain: true; text: Translations.t.clock.stop; onClicked: root.answer("stop") }
        }
    }
    FileView {
        id: file
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-edit-alarm`
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
    }
}
