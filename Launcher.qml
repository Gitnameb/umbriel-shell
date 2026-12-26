import QtQuick
import Quickshell
import Quickshell.Wayland

// Launcher: applications on the left, quick settings on the right and session actions at the bottom.
PanelWindow {
    id: root

    readonly property var results: {
        const normalized = t => (t ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
        const query = normalized(searchField.text.trim());
        const score = a => {
            const name = normalized(a.name);
            return name.startsWith(query) ? 0
                : name.includes(query) ? 1
                : normalized(`${a.genericName} ${a.comment} ${a.keywords.join(" ")}`).includes(query) ? 2 : -1;
        };
        return DesktopEntries.applications.values
            .map(a => ({ app: a, score: score(a) }))
            .filter(r => r.score >= 0)
            .sort((x, y) => x.score - y.score || x.app.name.localeCompare(y.app.name))
            .map(r => r.app);
    }

    // Restart and shut down ask for a second click.
    property string confirming: ""
    onVisibleChanged: {
        confirming = "";
        quickSettings.page = "";
        searchField.forceActiveFocus();
        if (visible) {
            Brightness.read();
        }
    }
    Connections {
        target: Wifi
        function onAboutToAskPassword() { root.visible = false; }
    }

    function toggle() {
        searchField.text = "";
        appList.currentIndex = 0;
        visible = !visible;
    }
    function launch(app) {
        if (!app) {
            return;
        }
        visible = false;
        if (app.runInTerminal) {
            Quickshell.execDetached({ command: ["foot", ...app.command], workingDirectory: app.workingDirectory });
        } else {
            app.execute();
        }
    }

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "shell-launcher"

    MouseArea { anchors.fill: parent; onClicked: root.visible = false }

    Rectangle {
        // Above the button that opens it. The window covers the bar too.
        anchors { left: parent.left; leftMargin: 8; bottom: parent.bottom; bottomMargin: Theme.barHeight + 8 }
        width: 860
        height: 510
        radius: Theme.radius + 4
        color: Theme.background
        border { width: 1; color: Theme.highlight }
        MouseArea { anchors.fill: parent }
        // Whatever the focused element does not handle.
        Keys.onEscapePressed: quickSettings.page !== "" ? quickSettings.back() : root.visible = false

        TextInput {
            id: searchField
            anchors { top: parent.top; left: parent.left; right: divider.left; margins: 18 }
            focus: true
            activeFocusOnTab: true
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: 17 }
            onTextChanged: appList.currentIndex = 0
            Keys.onDownPressed: appList.incrementCurrentIndex()
            Keys.onUpPressed: appList.decrementCurrentIndex()
            onAccepted: root.launch(root.results[appList.currentIndex])
            Text {
                visible: searchField.text === ""
                text: Translations.t.search
                color: Theme.mutedText
                font: searchField.font
            }
        }
        ListView {
            id: appList
            anchors {
                top: searchField.bottom; topMargin: 14
                bottom: line.top; left: parent.left; right: divider.left; margins: 10
            }
            clip: true
            model: root.results
            highlightMoveDuration: 0
            delegate: ShellButton {
                required property var modelData
                required property int index
                width: ListView.view.width
                height: 36
                maxWidth: width
                icon: Quickshell.iconPath(modelData.icon, "application-x-executable")
                text: modelData.name
                active: ListView.isCurrentItem
                onClicked: root.launch(modelData)
            }
        }

        Rectangle {
            id: divider
            anchors { top: parent.top; bottom: line.top; right: parent.right; rightMargin: quickSettings.width + 28 }
            width: 1
            color: Theme.highlight
        }
        QuickSettings {
            id: quickSettings
            anchors { top: parent.top; topMargin: 14; right: parent.right; rightMargin: 14 }
            open: root.visible
        }

        Rectangle {
            id: line
            anchors { bottom: sessionRow.top; bottomMargin: 8; left: parent.left; right: parent.right }
            height: 1
            color: Theme.highlight
        }
        Row {
            id: sessionRow
            anchors { bottom: parent.bottom; bottomMargin: 8; right: parent.right; rightMargin: 10 }
            spacing: 4
            ShellButton {
                focusable: true
                glyph: "log-out"
                text: Translations.t.logOut
                // Umbriel already asks for confirmation.
                onClicked: { root.visible = false; Umbriel.action("session-quit"); }
            }
            Repeater {
                model: [
                    { command: "reboot", glyph: "restart", name: Translations.t.restart },
                    { command: "poweroff", glyph: "power", name: Translations.t.shutDown }
                ]
                ShellButton {
                    required property var modelData
                    readonly property bool armed: root.confirming === modelData.command
                    focusable: true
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
