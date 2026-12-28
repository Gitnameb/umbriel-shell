import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar
    required property var modelData
    signal launcherRequested(string tab)

    readonly property var workspaces: Umbriel.workspaces.filter(e => e.output === modelData.name)
    readonly property var current: workspaces.find(e => e.active) ?? null
    readonly property var layouts: ["stacking", "dwindle", "master", "scrolling"]

    // Without a fixed number of workspaces, Umbriel removes the empty ones: these must stay.
    readonly property string kept: Umbriel.isReady && Settings.isLoaded ? `output."${modelData.name}".` : ""
    readonly property int keptWorkspaces: Settings.shownWorkspaces
    onKeptChanged: keepWorkspaces()
    onKeptWorkspacesChanged: keepWorkspaces()
    Component.onCompleted: {
        keepWorkspaces();
        wait.restart();
    }
    function keepWorkspaces() {
        if (kept !== "") {
            Umbriel.getConfig(kept + "workspaces", value => {
                if ((value ?? "dynamic") === "dynamic") {
                    Umbriel.setConfig(kept + "min_workspaces", keptWorkspaces);
                }
            });
        }
    }

    screen: modelData
    readonly property bool isOnTop: Settings.barIsOnTop
    anchors { top: isOnTop; bottom: !isOnTop; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "shell-bar"

    // Hidden, only the last pixels of the screen take the pointer, and touching them brings the bar back.
    property bool launcherOpen: false
    readonly property int edge: 2
    readonly property bool wanted: !Settings.autoHideBar || hover.hovered || launcherOpen || Menus.open !== null
    property bool shown: true
    onWantedChanged: wait.restart()
    Timer {
        id: wait
        // Passing by the edge does not show it, and leaving it for a moment does not hide it.
        interval: bar.launcherOpen ? 0 : bar.wanted ? 120 : 400
        onTriggered: bar.shown = bar.wanted
    }
    readonly property bool hasIslands: Settings.barStyle === "islands"
    // A part of the bar with a background, without what is out of the screen while it hides.
    component Part: Region {
        required property Item part
        readonly property real from: part === panel ? 0 : part.x
        // As in PanelBorder.qml.
        readonly property int inset: Settings.panelBorder === "subtle" || Settings.barStyle === "full" ? 0 : 1
        x: panel.x + from + inset
        y: Math.max(0, panel.y + inset)
        width: part.width - 2 * inset
        height: Math.max(0, Math.min(bar.height, panel.y + panel.height - inset) - y)
        radius: Math.max(0, panel.corner - inset)
    }
    BackgroundEffect.blurRegion: !Appearance.hasBackdrop ? null : hasIslands ? islandsRegion : panelRegion
    Part { id: panelRegion; part: panel }
    Region {
        id: islandsRegion
        regions: [leftRegion, middleRegion, rightRegion]
    }
    Part { id: leftRegion; part: leftIsland }
    Part { id: middleRegion; part: middleIsland }
    Part { id: rightRegion; part: rightIsland }
    // The on-screen keyboard goes above the bar, which makes room for both; at the top, ScreenKeyboardRoom.qml does it.
    readonly property int keyboardHeight: !isOnTop && Settings.screenKeyboardMakesRoom && ScreenKeyboard.output === modelData.name ? ScreenKeyboard.reservedHeight : 0
    exclusionMode: Settings.autoHideBar && keyboardHeight === 0 ? ExclusionMode.Ignore : ExclusionMode.Normal
    exclusiveZone: (Settings.autoHideBar ? 0 : implicitHeight) + keyboardHeight
    // What is not bar lets the mouse through. Hiding, all of it counts, or the edge would not keep it there.
    mask: Settings.autoHideBar ? wholeRegion : hasIslands ? islandsRegion : panelRegion
    Region {
        id: wholeRegion
        y: bar.isOnTop ? 0 : bar.height - height
        width: bar.width
        height: bar.shown ? bar.height : bar.edge
    }

    Item {
        anchors.fill: parent
        // Around the bar and not above it, so that the buttons notice the mouse too.
        HoverHandler { id: hover }

        Rectangle {
            id: panel
            readonly property int corner: Settings.barStyle === "full" ? 0 : 14
            x: Theme.barMargin
            width: parent.width - 2 * x
            height: Theme.barPanelHeight
            y: bar.isOnTop ? (bar.shown ? Theme.barMargin : -height) : bar.shown ? 0 : bar.height
            // Out of sight it must not keep any button hovered, or its tooltip would stay.
            visible: Math.abs(y) < height
            layer.enabled: Appearance.opacity < Appearance.faint
            layer.effect: TextShadow {}
            color: bar.hasIslands ? "transparent" : Theme.panel
            radius: corner
            border { width: Settings.barStyle === "floating" ? Theme.panelBorderWidth : 0; color: Theme.panelBorder }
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
            component Island: Rectangle {
                visible: bar.hasIslands
                height: parent.height
                radius: panel.corner
                color: Theme.panel
                border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
            }
            Island { id: leftIsland; width: leftSide.width + 12 }
            // What plays and its lyrics make it grow, each one to its side of the clock.
            Island {
                id: middleIsland
                x: (music.visible ? music.x : clock.x) - 6
                width: (lyrics.visible ? lyrics.x + lyrics.width : clock.x + clock.width) + 6 - x
            }
            Island { id: rightIsland; x: parent.width - width; width: rightSide.width + 12 }
            // From one side to what is in the middle.
            readonly property int space: bar.hasIslands ? 20 : 12
            Row {
                id: leftSide
                anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
                spacing: 4
                // Each one centered: they are not all as tall.
                ShellButton {
                    id: launcherButton
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Distro.logo
                    text: Distro.logo === "" ? Translations.t.applications : ""
                    onClicked: bar.launcherRequested("apps")
                    Tooltip {
                        anchorItem: launcherButton
                        visible: launcherButton.hovered && !bar.launcherOpen
                        text: Translations.t.applications
                        shortcut: Shortcuts.of("launcher toggle")
                    }
                }
                Repeater {
                    // The first ones, and the rest only while in use: the shortcuts reach them.
                    model: ScriptModel { values: bar.workspaces.filter(e => e.active || e.occupied || e.index <= Settings.shownWorkspaces).map(e => e.id) }
                    Workspace { anchors.verticalCenter: parent?.verticalCenter }
                }
                // Next to the workspaces, as it is the mode of the one on screen.
                ShellButton {
                    id: layoutButton
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: bar.current?.layout ?? ""
                    Tooltip {
                        anchorItem: layoutButton
                        visible: layoutButton.hovered && !layoutMenu.visible
                        text: Translations.t[bar.current?.layout] ?? ""
                    }
                    active: layoutMenu.visible
                    onClicked: Menus.toggle(layoutMenu)
                    BarMenu {
                        id: layoutMenu
                        anchorItem: layoutButton
                        Repeater {
                            model: bar.layouts
                            ShellButton {
                                required property string modelData
                                width: 180
                                glyph: modelData
                                text: Translations.t[modelData]
                                shortcut: Shortcuts.of(`workspace-set-layout ${modelData}`)
                                textColor: modelData === bar.current?.layout ? Theme.accent : Theme.text
                                onClicked: {
                                    Umbriel.action("workspace-set-layout", { layout: modelData });
                                    layoutMenu.visible = false;
                                }
                            }
                        }
                    }
                }
            }

            // In the center of the screen; it only moves aside if one of the sides reaches it.
            Clock {
                id: clock
                anchors.verticalCenter: parent.verticalCenter
                x: Math.round(Math.max(leftSide.x + leftSide.width + panel.space,
                    Math.min((parent.width - width) / 2, rightSide.x - width - panel.space)))
                onClicked: bar.launcherRequested("calendar")
            }
            // What is playing on one side of the clock, and its lyrics on the other.
            MusicButton {
                id: music
                anchors { right: clock.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                maximumWidth: Math.min(260, clock.x - leftSide.x - leftSide.width - panel.space - 6)
                onClicked: bar.launcherRequested("music")
            }
            LyricsLine {
                id: lyrics
                anchors { left: clock.right; leftMargin: 6; verticalCenter: parent.verticalCenter }
                maximumWidth: Math.min(420, rightSide.x - clock.x - clock.width - panel.space - 6)
                shown: bar.shown
                onClicked: bar.launcherRequested("music")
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
                    color: Theme.tray
                    Row {
                        id: trayRow
                        anchors.centerIn: parent
                        Repeater {
                            model: SystemTray.items
                            ShellButton {
                                id: trayItem
                                required property var modelData
                                padding: 4
                                color: hovered ? Qt.lighter(Theme.tray, 1.4) : "transparent"
                                icon: modelData.icon
                                active: trayMenu.visible
                                buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                onClicked: event => {
                                    if (event.button === Qt.MiddleButton) {
                                        modelData.secondaryActivate();
                                    } else if (modelData.hasMenu && (event.button === Qt.RightButton || modelData.onlyMenu)) {
                                        trayMenu.toggle();
                                    } else {
                                        modelData.activate();
                                    }
                                }
                                TrayMenu { id: trayMenu; anchorItem: trayItem; handle: trayItem.modelData.menu }
                            }
                        }
                    }
                }
                HardwareButton { shown: bar.shown }
                NetworkButton {}
                SoundButton {}
                NotificationButton { onClicked: bar.launcherRequested("notifications") }
            }
        }
        // Apart from the panel, or the shadow of its text would also fall on them.
        Item {
            x: panel.x
            y: panel.y
            width: panel.width
            height: panel.height
            visible: panel.visible
            PanelBorder {
                visible: !bar.hasIslands
                radius: panel.corner
                isLine: Settings.barStyle === "full"
                lineIsAtBottom: bar.isOnTop
            }
            Repeater {
                model: bar.hasIslands ? [leftIsland, middleIsland, rightIsland] : []
                Item {
                    required property Item modelData
                    x: modelData.x
                    width: modelData.width
                    height: modelData.height
                    PanelBorder { radius: panel.corner }
                }
            }
        }
    }
}
