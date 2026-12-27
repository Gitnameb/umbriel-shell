import QtQuick
import Quickshell
import Quickshell.Wayland

// Small menu next to a bar button, away from the edge of the screen; clicking outside closes it.
PopupWindow {
    id: root
    required property Item anchorItem
    // Which way it grows: leftwards for buttons near the right edge.
    property bool growRight: false
    default property alias content: panel.content

    anchor.item: anchorItem
    readonly property int side: Settings.barIsOnTop ? Edges.Bottom : Edges.Top
    anchor.edges: side | (growRight ? Edges.Left : Edges.Right)
    anchor.gravity: side | (growRight ? Edges.Right : Edges.Left)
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
    color: "transparent"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    Region { id: blurred; item: panel; radius: panel.radius }
    implicitWidth: panel.implicitWidth
    implicitHeight: panel.implicitHeight

    MenuPanel { id: panel; anchors.fill: parent }
}
