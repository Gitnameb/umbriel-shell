import QtQuick
import Quickshell
import Quickshell.Wayland

// Small menu centered on a bar button; clicking outside closes it.
PopupWindow {
    id: root
    required property Item anchorItem
    default property alias content: panel.content

    anchor.item: anchorItem
    readonly property int side: Settings.barIsOnTop ? Edges.Bottom : Edges.Top
    anchor.edges: side
    anchor.gravity: side
    // Near the edges of the screen it moves aside just enough to keep some space.
    anchor.onAnchoring: {
        const center = anchorItem.mapToItem(null, anchorItem.width / 2, 0).x;
        const room = implicitWidth / 2 + 8;
        const shift = Math.round(Math.max(room, Math.min((anchorItem.QsWindow.window?.width ?? 0) - room, center)) - center);
        anchor.margins.left = shift;
        anchor.margins.right = -shift;
    }
    anchor.margins.top: Settings.barIsOnTop ? 0 : -10
    anchor.margins.bottom: Settings.barIsOnTop ? -10 : 0
    grabFocus: true
    onVisibleChanged: {
        if (visible) {
            Menus.open = root;
        } else if (Menus.open === root) {
            Menus.open = null;
        }
    }
    Component.onDestruction: {
        if (Menus.open === root) {
            Menus.open = null;
        }
    }
    color: "transparent"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    PanelRegion { id: blurred; panel: panel }
    implicitWidth: panel.implicitWidth
    implicitHeight: panel.implicitHeight

    MenuPanel { id: panel; anchors.fill: parent }
    PanelBorder { radius: panel.radius }
}
