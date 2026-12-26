import QtQuick
import Quickshell
import Quickshell.Wayland

// Small menu above a bar button; clicking outside closes it.
PopupWindow {
    id: root
    required property Item anchorItem
    // Which way it grows: leftwards for buttons near the right edge.
    property bool growRight: false
    default property alias content: column.data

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
    BackgroundEffect.blurRegion: Appearance.isTransparent ? blurred : null
    Region { id: blurred; item: panel; radius: panel.radius }
    implicitWidth: column.implicitWidth + 12
    implicitHeight: column.implicitHeight + 12

    Rectangle {
        id: panel
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.panel
        border { width: 1; color: Theme.panelBorder }
        Column {
            id: column
            x: 6
            y: 6
            spacing: 2
        }
    }
}
