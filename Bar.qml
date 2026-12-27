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
    color: "transparent"
    WlrLayershell.namespace: "shell-bar"

    // Hidden, only the last pixels of the screen take the pointer, and touching them brings the bar back.
    property bool launcherOpen: false
    readonly property int edge: 2
    readonly property bool wanted: !Settings.autoHideBar || hover.hovered || launcherOpen || Menus.open !== null
    property bool shown: true
    onWantedChanged: wait.restart()
    Component.onCompleted: wait.restart()
    Timer {
        id: wait
        // Passing by the edge does not show it, and leaving it for a moment does not hide it.
        interval: bar.launcherOpen ? 0 : bar.wanted ? 120 : 400
        onTriggered: bar.shown = bar.wanted
    }
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    Region { id: blurred; y: panel.y; width: bar.width; height: Math.max(0, bar.height - y) }
    // The on-screen keyboard goes above the bar, which makes room for both.
    readonly property int keyboardHeight: Settings.screenKeyboardMakesRoom && ScreenKeyboard.output === modelData.name ? ScreenKeyboard.reservedHeight : 0
    exclusionMode: Settings.autoHideBar && keyboardHeight === 0 ? ExclusionMode.Ignore : ExclusionMode.Normal
    exclusiveZone: (Settings.autoHideBar ? 0 : implicitHeight) + keyboardHeight
    mask: Region {
        y: bar.height - height
        width: bar.width
        height: bar.shown ? bar.height : bar.edge
    }

    Item {
        anchors.fill: parent
        // Around the bar and not above it, so that the buttons notice the mouse too.
        HoverHandler { id: hover }

        Rectangle {
            id: panel
            width: parent.width
            height: parent.height
            y: bar.shown ? 0 : height
            // Out of sight it must not keep any button hovered, or its tooltip would stay.
            visible: y < height
            color: Theme.panel
            Behavior on y { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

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
                HardwareButton { part: Hardware.processor; glyph: "cpu"; title: Translations.t.processor; shown: bar.shown }
                HardwareButton { part: Hardware.graphics; glyph: "gpu"; title: Translations.t.graphics; shown: bar.shown }
                EthernetButton {}
                WifiButton {}
                BluetoothButton {}
                AudioButton { node: Pipewire.defaultAudioSource; isInput: true }
                AudioButton { node: Pipewire.defaultAudioSink }
                NotificationButton { onClicked: bar.launcherRequested("notifications") }
            }
        }
    }
}
