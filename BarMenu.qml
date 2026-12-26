import QtQuick
import Quickshell
import Quickshell.Wayland

// Small menu above a bar button; clicking outside closes it.
PopupWindow {
    id: root
    required property Item anchorItem
    // Which way it grows: leftwards for buttons near the right edge.
    property bool growRight: false
    default property alias content: panel.content

    anchor.item: anchorItem
    anchor.edges: Edges.Top | (growRight ? Edges.Left : Edges.Right)
    anchor.gravity: Edges.Top | (growRight ? Edges.Right : Edges.Left)
    anchor.margins.top: -10
    grabFocus: true
    onVisibleChanged: {
        if (visible) {
            Menus.open = root;
        } else if (Menus.open === root) {
            Menus.open = null;
        }
    }
    color: "transparent"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    Region { id: blurred; item: panel; radius: panel.radius }
    implicitWidth: panel.implicitWidth
    implicitHeight: panel.implicitHeight

    MenuPanel { id: panel }
}
