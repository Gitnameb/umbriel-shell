import QtQuick
import Quickshell
import Quickshell.Wayland

// The on-screen keyboard, at the bottom of the screen or wherever it is dragged to by its handle. It never takes the focus from the
// window that is being written in.
PanelWindow {
    id: root
    signal settingsRequested()
    readonly property bool shown: ScreenKeyboard.isOpen && ScreenKeyboard.rows.length > 0
    readonly property int available: screen?.width ?? 1280
    readonly property int handleHeight: 16
    readonly property int barHeight: 38
    readonly property int margin: 8
    readonly property int panelWidth: Math.min(available - 16, Math.round(620 + (available - 636) * ScreenKeyboard.size))

    screen: Quickshell.screens.find(s => s.name === ScreenKeyboard.output) ?? Quickshell.screens[0]
    // It leaves after sliding out.
    visible: shown || leaving.running
    onShownChanged: {
        if (!shown) {
            leaving.restart();
        }
    }
    Timer { id: leaving; interval: 200 }
    // The window covers the screen except the bar and only the panel moves in it, because a window that follows the pointer shakes.
    anchors { top: true; bottom: true; left: true; right: true }
    mask: Region { item: panel }
    // The bar is not there with a window in fullscreen, such as a game.
    readonly property bool hasBar: !Settings.autoHideBar && !Umbriel.hasFullscreen(ScreenKeyboard.output)
    margins.bottom: hasBar && !Settings.barIsOnTop ? Theme.barHeight : 0
    margins.top: hasBar && Settings.barIsOnTop ? Theme.barHeight : 0
    readonly property int panelHeight: keys.implicitHeight
    readonly property bool isDocked: shown && !ScreenKeyboard.isFloating
    // The bar makes room for it.
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "shell-keyboard"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    PanelRegion { id: blurred; panel: panel }
    Binding {
        target: ScreenKeyboard
        property: "reservedHeight"
        value: root.isDocked ? root.panelHeight + root.margin : 0
    }
    Binding {
        target: ScreenKeyboard
        property: "coveredHeight"
        value: root.isDocked ? root.panelHeight + root.margin + root.margins.bottom : 0
    }

    Rectangle {
        id: panel
        // Free space around it.
        readonly property real spaceX: Math.max(1, root.width - width - 2 * root.margin)
        readonly property real spaceY: Math.max(1, root.height - height - 2 * root.margin)
        width: root.panelWidth
        height: root.panelHeight
        // Whole pixels, for the blur behind to match its edges.
        x: root.margin + Math.round(spaceX * (handle.isDragging ? handle.placeX : ScreenKeyboard.isFloating ? Settings.screenKeyboardX : 0.5))
        y: root.margin + Math.round(spaceY * (handle.isDragging ? handle.placeY : ScreenKeyboard.isFloating ? Settings.screenKeyboardY : 1))
            + (root.shown ? 0 : ScreenKeyboard.isFloating ? 30 : height + 60)
        opacity: root.shown ? 1 : 0
        radius: 18
        color: Theme.panel
        border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
        PanelBorder { z: 1; radius: parent.radius }
        Behavior on x { enabled: root.shown && !handle.isDragging; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: !handle.isDragging; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 120 } }

        ScreenKeyboardKeys {
            id: keys
            layer.enabled: Appearance.hasTextShadow
            layer.effect: TextShadow {}
            anchors.fill: parent
            visible: !ScreenKeyboard.showsClipboard
            hasTools: ScreenKeyboard.hasTools
            topSpace: root.handleHeight + root.barHeight - padding
            maximumHeight: (root.screen?.height ?? 720) * 0.5
        }
        ScreenKeyboardBar {
            layer.enabled: Appearance.hasTextShadow
            layer.effect: TextShadow {}
            x: keys.padding
            y: root.handleHeight
            width: parent.width - 2 * keys.padding
            height: root.barHeight
            onSettingsRequested: root.settingsRequested()
        }
        Loader {
            active: ScreenKeyboard.showsClipboard
            layer.enabled: Appearance.hasTextShadow
            layer.effect: TextShadow {}
            anchors { fill: parent; margins: keys.padding + 3; topMargin: root.handleHeight + root.barHeight + 4 }
            sourceComponent: ScreenKeyboardClipboard {}
        }
        // Drag it to move the keyboard; let go of it at the bottom and it stays there again, with its room.
        MouseArea {
            id: handle
            property bool isDragging: false
            property real placeX: 0.5
            property real placeY: 1
            // Where the panel was taken from.
            property point grip
            readonly property bool isAtBottom: isDragging && (1 - placeY) * panel.spaceY < 40
            width: parent.width
            height: root.handleHeight
            hoverEnabled: true
            preventStealing: true
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onPressed: mouse => grip = Qt.point(mouse.x, mouse.y)
            onPositionChanged: mouse => {
                if (!pressed) {
                    return;
                }
                if (!isDragging && Math.hypot(mouse.x - grip.x, mouse.y - grip.y) < 8) {
                    return;
                }
                const position = mapToItem(panel.parent, mouse.x, mouse.y);
                placeX = Math.max(0, Math.min(1, (position.x - grip.x - root.margin) / panel.spaceX));
                placeY = Math.max(0, Math.min(1, (position.y - grip.y - root.margin) / panel.spaceY));
                isDragging = true;
            }
            onReleased: {
                if (isDragging) {
                    Settings.screenKeyboardFloats = !isAtBottom;
                    if (!isAtBottom) {
                        Settings.screenKeyboardX = placeX;
                        Settings.screenKeyboardY = placeY;
                    }
                }
                isDragging = false;
            }
            onCanceled: isDragging = false
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 8
                width: handle.isDragging ? 56 : 40
                height: 4
                radius: 2
                // With color where letting go leaves it at the bottom.
                color: handle.isAtBottom ? Theme.accent : Theme.mutedText
                opacity: handle.isDragging || handle.containsMouse ? 1 : 0.5
                Behavior on width { NumberAnimation { duration: 120 } }
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
        }
    }
}
