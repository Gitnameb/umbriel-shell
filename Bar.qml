import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar
    required property var modelData
    signal launcherRequested(string tab)
    signal launcherDismissed()
    // Above what is in fullscreen, and without taking room.
    property bool isRaised: false
    // The mouse moved over it.
    signal used()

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
    // Next to the launcher, for its menus to be over it. Not under what is in fullscreen, where the change would be lost.
    WlrLayershell.layer: isRaised || launcherOpen && !Umbriel.hasFullscreen(modelData.name) ? WlrLayer.Overlay : WlrLayer.Top

    // Hidden, only the last pixels of the screen take the pointer, and touching them brings the bar back.
    property bool launcherOpen: false
    readonly property int edge: 2
    readonly property bool wanted: !Settings.autoHideBar || hover.hovered || launcherOpen || Menus.open !== null
    property bool shown: true
    property bool screensAreOff: false
    onWantedChanged: wait.restart()
    Timer {
        id: wait
        // Passing by the edge does not show it, and leaving it for a moment does not hide it.
        interval: bar.launcherOpen ? 0 : bar.wanted ? 120 : 400
        onTriggered: bar.shown = bar.wanted
    }
    readonly property bool hasIslands: Settings.barStyle === "islands"
    // A part of the bar with a background, without what is out of the screen while it hides.
    component Part: RoundRegion {
        required property Item part
        // As in PanelRegion.qml.
        readonly property int inset: Settings.panelBorder === "accent" && Settings.barStyle !== "full" ? 1 : 0
        left: panel.x + (part === panel ? 0 : part.x) + inset
        top: panel.y + (part === panel ? 0 : part.y) + inset
        right: left + part.width - 2 * inset
        bottom: top + part.height - 2 * inset
        corner: part.radius - inset
        highest: 0
        lowest: bar.height
    }
    BackgroundEffect.blurRegion: !Appearance.hasBackdrop ? null : hasIslands ? islandsRegion : panelRegion
    Part { id: panelRegion; part: panel }
    Region {
        id: islandsRegion
        regions: Array.from({ length: islands.count }, (_, i) => islands.itemAt(i)?.region).filter(r => r)
    }
    // The on-screen keyboard goes above the bar, which makes room for both; at the top, ScreenKeyboardRoom.qml does it.
    readonly property int keyboardHeight: !isOnTop && Settings.screenKeyboardMakesRoom && ScreenKeyboard.output === modelData.name ? ScreenKeyboard.reservedHeight : 0
    exclusionMode: isRaised || Settings.autoHideBar && keyboardHeight === 0 ? ExclusionMode.Ignore : ExclusionMode.Normal
    exclusiveZone: (Settings.autoHideBar ? 0 : implicitHeight) + keyboardHeight
    // What is not bar lets the mouse through. Hiding, all of it counts, or the edge would not keep it there.
    // With the launcher open too, as a click out of it closes it.
    mask: Settings.autoHideBar || launcherOpen ? wholeRegion : hasIslands ? islandsRegion : panelRegion
    Region {
        id: wholeRegion
        y: bar.isOnTop ? 0 : bar.height - height
        width: bar.width
        height: bar.shown ? bar.height : bar.edge
    }

    Item {
        anchors.fill: parent
        // Around the bar and not above it, so that the buttons notice the mouse too.
        HoverHandler { id: hover; onPointChanged: bar.used() }
        MouseArea {
            anchors.fill: parent
            enabled: bar.launcherOpen
            onClicked: {
                if (Menus.justClosed === null) {
                    bar.launcherDismissed();
                }
            }
        }

        Rectangle {
            id: panel
            readonly property int corner: Settings.barStyle === "full" ? 0 : 14
            x: Theme.barMargin
            width: parent.width - 2 * x
            height: Theme.barPanelHeight
            y: bar.isOnTop ? (bar.shown ? Theme.barMargin : -height) : bar.shown ? 0 : bar.height
            // Out of sight it must not keep any button hovered, or its tooltip would stay.
            visible: Math.abs(y) < height
            layer.enabled: Appearance.hasTextShadow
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
            // Each thing in the bar is an island as big as in the other styles, which lights up whole, instead of putting groups inside of others.
            readonly property var parts: !bar.hasIslands ? [] : [...Array.from(leftSide.children), music, clock, lyrics, ...Array.from(rightSide.children)]
                .filter(item => item.visible && item.width > 0)
            Repeater {
                id: islands
                model: ScriptModel { values: panel.parts }
                Rectangle {
                    id: island
                    required property Item modelData
                    readonly property Region region: Part { part: island }
                    x: modelData.x + (modelData.parent === panel ? 0 : modelData.parent?.x ?? 0)
                    width: modelData.width
                    y: modelData.y + (modelData.parent === panel ? 0 : modelData.parent?.y ?? 0)
                    height: modelData.height
                    radius: modelData.radius
                    color: Theme.panel
                    border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
                }
            }
            readonly property int gap: bar.hasIslands ? 6 : 4
            readonly property int edge: bar.hasIslands ? 0 : 6
            // From one side to what is in the middle.
            readonly property int space: 12
            Row {
                id: leftSide
                anchors { left: parent.left; leftMargin: panel.edge; verticalCenter: parent.verticalCenter }
                spacing: panel.gap
                // Each one centered: they are not all as tall.
                ShellButton {
                    id: launcherButton
                    height: 34
                    anchors.verticalCenter: parent.verticalCenter
                    // Almost as tall as the bar, like the clock.
                    icon: Distro.logo
                    iconSize: 30
                    // A square.
                    padding: icon !== "" ? 2 : 8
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
                    Workspace {
                        anchors.verticalCenter: parent?.verticalCenter
                        onUsed: bar.launcherDismissed()
                    }
                }
                // Next to the workspaces, as it is the mode of the one on screen.
                ShellButton {
                    id: layoutButton
                    grows: true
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
                launcherOpen: bar.launcherOpen
                onTimeClicked: bar.launcherRequested("clock")
                onDateClicked: bar.launcherRequested("calendar")
                onWeatherClicked: bar.launcherRequested("weather")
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
                anchors { right: parent.right; rightMargin: panel.edge; verticalCenter: parent.verticalCenter }
                spacing: panel.gap
                // Each one centered: they are not all as tall.
                // System tray: background applications, grouped like the windows of a workspace.
                Rectangle {
                    id: tray
                    readonly property bool isGrown: trayHover.hovered
                    HoverHandler { id: trayHover }
                    Behavior on implicitHeight { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    visible: SystemTray.items.values.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: trayRow.implicitWidth + 8
                    implicitHeight: isGrown ? 34 : 28
                    radius: Theme.radius
                    color: Theme.tray
                    Row {
                        id: trayRow
                        anchors.centerIn: parent
                        Repeater {
                            model: SystemTray.items
                            ShellButton {
                                id: trayItem
                                anchors.verticalCenter: parent?.verticalCenter
                                required property var modelData
                                padding: 4
                                growth: tray.isGrown ? 1.15 : 1
                                color: hovered ? Qt.lighter(Theme.tray, 1.4) : "transparent"
                                icon: Icons.ofTray(modelData.icon)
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
                HardwareButton { anchors.verticalCenter: parent.verticalCenter; shown: bar.shown && !bar.screensAreOff }
                NetworkButton { anchors.verticalCenter: parent.verticalCenter }
                SoundButton { anchors.verticalCenter: parent.verticalCenter }
                BatteryButton { anchors.verticalCenter: parent.verticalCenter }
                // What comes and goes, together. As tall as the launcher button, at the other end.
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: newsRow.implicitWidth + 4
                    implicitHeight: 34
                    radius: Theme.radius
                    color: "transparent"
                    Row {
                        id: newsRow
                        anchors.centerIn: parent
                        // As close as the icons that share a button.
                        DisksButton { grows: true; height: 30; padding: 4; iconSize: 22 }
                        NotificationButton { grows: true; height: 30; padding: 4; iconSize: 22; onClicked: bar.launcherRequested("notifications") }
                    }
                }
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
                model: ScriptModel { values: panel.parts }
                Item {
                    required property Item modelData
                    x: modelData.x + (modelData.parent === panel ? 0 : modelData.parent?.x ?? 0)
                    width: modelData.width
                    y: modelData.y + (modelData.parent === panel ? 0 : modelData.parent?.y ?? 0)
                    height: modelData.height
                    PanelBorder { radius: parent.modelData.radius }
                }
            }
        }
    }
}
