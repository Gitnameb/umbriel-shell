import QtQuick
import Quickshell

// What the background effect has to cover of a panel placed directly in its window.
// It has whole pixels and the round corners do not: where PanelBorder.qml paints them, it stays under the paint.
// Not with the item of the region, which would miss that the panel moves along with what it is in.
Region {
    id: root
    required property Item panel
    property bool isPainted: Settings.panelBorder !== "subtle"
    readonly property int inset: isPainted ? 1 : 0
    x: Math.round(panel.x) + inset
    y: Math.round(panel.y) + inset
    width: Math.round(panel.width) - 2 * inset
    height: Math.round(panel.height) - 2 * inset
    radius: Math.max(0, panel.radius - inset)
}
