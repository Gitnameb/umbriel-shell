import QtQuick
import Quickshell
import Quickshell.Wayland

// Window menu under the application icon that Umbriel draws on a window. It covers the screen, since a popup needs a click
// on the shell and this one is on Umbriel; that way any click outside also closes it.
PanelWindow {
    id: root
    property string windowId: ""
    property var place: Qt.point(0, 0)
    readonly property var windowInfo: Umbriel.windows.find(w => w.id === windowId) ?? null
    readonly property int margin: 6

    visible: false
    onVisibleChanged: {
        if (visible) {
            Menus.open = root;
        } else if (Menus.open === root) {
            Menus.open = null;
        }
    }
    onWindowInfoChanged: {
        if (!windowInfo) {
            visible = false;
        }
    }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    Region { id: blurred; item: panel; radius: panel.radius }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-window-menu"

    Connections {
        target: Umbriel
        function onWindowMenuRequested(window, x, y) {
            const screen = Quickshell.screens.find(s => x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height);
            if (!screen) {
                return;
            }
            Menus.close();
            root.screen = screen;
            root.place = Qt.point(x - screen.x, y - screen.y);
            root.windowId = window;
            root.visible = root.windowInfo !== null;
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: root.visible = false
    }
    MenuPanel {
        id: panel
        x: Math.max(root.margin, Math.min(root.place.x, root.width - width - root.margin))
        y: Math.max(root.margin, Math.min(root.place.y + root.margin, root.height - height - root.margin))
        // Between two options it does not close.
        MouseArea { parent: panel; z: -1; anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        WindowOptions {
            windowInfo: root.windowInfo ?? {}
            app: DesktopEntries.heuristicLookup(root.windowInfo?.app_id ?? "")
            onChosen: root.visible = false
        }
    }
}
