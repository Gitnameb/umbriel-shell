import QtQuick
import Quickshell

// What to do with the session and the computer, next to its button in the launcher. Clicking outside closes it.
MouseArea {
    id: root
    // Of its lower left corner.
    property point place
    // Restart and shut down ask for a second click.
    property string confirming: ""
    signal chosen()

    visible: false
    onVisibleChanged: confirming = ""
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true
    onClicked: visible = false
    onWheel: event => event.accepted = true
    Keys.onEscapePressed: visible = false

    component Option: ShellButton {
        width: 200
        maxWidth: width
        height: 34
        focusable: true
    }
    Rectangle {
        x: root.place.x
        y: root.place.y - height
        width: options.width + 12
        height: options.height + 12
        radius: Theme.radius
        color: Theme.solidSurface
        border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
        PanelBorder { z: 1; radius: parent.radius }
        MouseArea { anchors.fill: parent }
        Column {
            id: options
            x: 6
            y: 6
            spacing: 2
            Option {
                glyph: "lock"
                text: Translations.t.lock
                shortcut: Shortcuts.of("/lock.sh")
                onClicked: { root.chosen(); Quickshell.execDetached([Quickshell.shellPath("lock.sh")]); }
            }
            Option {
                glyph: "log-out"
                text: Translations.t.logOut
                shortcut: Shortcuts.of("session-quit")
                // Umbriel already asks for confirmation.
                onClicked: { root.chosen(); Umbriel.action("session-quit"); }
            }
            Repeater {
                model: [
                    { command: "reboot", glyph: "restart", name: Translations.t.restart },
                    { command: "poweroff", glyph: "power", name: Translations.t.shutDown }
                ]
                Option {
                    required property var modelData
                    readonly property bool armed: root.confirming === modelData.command
                    glyph: modelData.glyph
                    text: armed ? Translations.t.confirm.arg(modelData.name) : modelData.name
                    textColor: armed ? Theme.warning : Theme.text
                    onClicked: {
                        if (armed) {
                            Quickshell.execDetached(["systemctl", modelData.command]);
                        } else {
                            root.confirming = modelData.command;
                        }
                    }
                }
            }
        }
    }
}
