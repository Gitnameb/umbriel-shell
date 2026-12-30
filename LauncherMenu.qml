import QtQuick
import Quickshell
import Quickshell.Wayland

// Menu over the launcher. It has its own window, or the background effect would not reach what is behind it.
PopupWindow {
    id: root
    // Of its corner, in the window of the launcher.
    property point place
    property int gravity: Edges.Bottom | Edges.Right
    default property alias content: panel.content

    anchor.rect.x: place.x
    anchor.rect.y: place.y
    anchor.edges: Edges.Top | Edges.Left
    anchor.gravity: gravity
    grabFocus: true
    onVisibleChanged: {
        if (visible) {
            Menus.open = root;
            panel.forceActiveFocus();
        } else if (Menus.open === root) {
            Menus.open = null;
        }
    }
    color: "transparent"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    PanelRegion { id: blurred; panel: panel }
    implicitWidth: panel.implicitWidth
    implicitHeight: panel.implicitHeight

    MenuPanel {
        id: panel
        anchors.fill: parent
        color: Theme.menuOverPanel
        focus: true
        Keys.onEscapePressed: root.visible = false
        Keys.onPressed: event => KeyNav.handle(panel, event, () => {})
    }
    PanelBorder { radius: panel.radius }
}
