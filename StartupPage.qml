import QtQuick
import Quickshell
import Quickshell.Io

// What happens when the computer starts: whether the menu of GRUB is shown.
Column {
    id: root
    // For the window that asks for the password to be in sight.
    signal leaving()
    signal returning()
    // What is chosen and how that leaves the menu ("shown" or "hidden"), as boot-menu.sh tells. Empty without GRUB.
    property string chosen: ""
    property string result: ""
    property bool isRead: false
    property bool hasFailed: false
    readonly property var modes: [
        { name: "automatic", title: Translations.t.bootMenuAutomatic, status: Translations.t.bootMenuAutomaticAbout },
        { name: "shown", title: Translations.t.bootMenuShown, status: Translations.t.bootMenuShownAbout },
        { name: "hidden", title: Translations.t.bootMenuHidden, status: Translations.t.bootMenuHiddenAbout }
    ]
    spacing: 8

    Column {
        visible: root.chosen !== ""
        width: parent.width
        spacing: 2
        Repeater {
            model: root.modes
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === root.modes.length - 1
                title: modelData.title
                status: modelData.name !== "automatic" || !active ? modelData.status
                    : root.result === "hidden" ? Translations.t.oneSystem
                    : root.result === "shown" ? Translations.t.severalSystems : modelData.status
                active: root.chosen === modelData.name
                endGlyph: active ? "check" : ""
                enabled: !change.running
                onClicked: {
                    if (active) {
                        return;
                    }
                    root.hasFailed = false;
                    root.leaving();
                    change.exec(["sh", Quickshell.shellPath("boot-menu.sh"), "set", modelData.name]);
                }
            }
        }
    }
    Hint {
        visible: root.isRead
        width: parent.width
        height: implicitHeight + 8
        text: root.chosen === "" ? Translations.t.noBootMenu : root.hasFailed ? Translations.t.notChanged : Translations.t.bootMenuAbout
        color: root.hasFailed ? Theme.warning : Theme.mutedText
    }

    Component.onCompleted: reader.running = true
    Process {
        id: reader
        command: ["sh", Quickshell.shellPath("boot-menu.sh"), "state"]
        stdout: StdioCollector {
            onStreamFinished: {
                [root.chosen, root.result] = [...text.trim().split(" "), ""];
                root.isRead = true;
            }
        }
    }
    Process {
        id: change
        onExited: code => {
            root.hasFailed = code !== 0;
            reader.running = true;
            root.returning();
        }
    }
}
