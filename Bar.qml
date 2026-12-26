import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar
    required property var modelData
    signal launcherRequested(string tab)

    readonly property var workspaces: Umbriel.workspaces.filter(e => e.output === modelData.name)
    readonly property var current: workspaces.find(e => e.active) ?? null
    readonly property var layouts: ["stacking", "dwindle", "master", "scrolling"]

    screen: modelData
    anchors { bottom: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: Theme.background
    WlrLayershell.namespace: "shell-bar"

    // Above everything, but lets the click through to whatever is below.
    MouseArea {
        z: 1
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: event => {
            Menus.close();
            event.accepted = false;
        }
    }
    Row {
        id: leftSide
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 4
        ShellButton { icon: Distro.logo; text: Distro.logo === "" ? Translations.t.applications : ""; onClicked: bar.launcherRequested("apps") }
        Repeater {
            model: ScriptModel { values: bar.workspaces.map(e => e.id) }
            Workspace {}
        }
    }

    // In the center of the screen; it only moves aside if one of the sides reaches it.
    Clock {
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round(Math.max(leftSide.x + leftSide.width + 12,
            Math.min((parent.width - width) / 2, rightSide.x - width - 12)))
        onClicked: bar.launcherRequested("calendar")
    }
    Row {
        id: rightSide
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 4
        // System tray: background applications, grouped like the windows of a workspace.
        Rectangle {
            visible: SystemTray.items.values.length > 0
            implicitWidth: trayRow.implicitWidth + 8
            implicitHeight: 28
            radius: Theme.radius
            color: Theme.highlight
            Row {
                id: trayRow
                anchors.centerIn: parent
                Repeater {
                    model: SystemTray.items
                    ShellButton {
                        id: trayItem
                        required property var modelData
                        padding: 4
                        color: hovered ? Qt.lighter(Theme.highlight, 1.4) : "transparent"
                        icon: modelData.icon
                        buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: event => {
                            if (event.button === Qt.MiddleButton) {
                                modelData.secondaryActivate();
                            } else if (modelData.hasMenu && (event.button === Qt.RightButton || modelData.onlyMenu)) {
                                const point = trayItem.mapToItem(null, 0, 0);
                                modelData.display(bar, point.x, point.y);
                            } else {
                                modelData.activate();
                            }
                        }
                    }
                }
            }
        }
        ShellButton {
            id: layoutButton
            text: Translations.t[bar.current?.layout] ?? ""
            active: layoutMenu.visible
            onClicked: Menus.toggle(layoutMenu)
            BarMenu {
                id: layoutMenu
                anchorItem: layoutButton
                Repeater {
                    model: bar.layouts
                    ShellButton {
                        required property string modelData
                        width: 150
                        text: Translations.t[modelData]
                        textColor: modelData === bar.current?.layout ? Theme.accent : Theme.text
                        onClicked: {
                            Umbriel.action("workspace-set-layout", { layout: modelData });
                            layoutMenu.visible = false;
                        }
                    }
                }
            }
        }
        EthernetButton {}
        WifiButton {}
        BluetoothButton {}
        AudioButton { node: Pipewire.defaultAudioSource; isInput: true }
        AudioButton { node: Pipewire.defaultAudioSink }
        NotificationButton { onClicked: bar.launcherRequested("notifications") }
    }
}
