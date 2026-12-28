import QtQuick

// What the background effect has to cover of a panel placed directly in its window.
// It has whole pixels and the round corners do not: under a line of the accent color, which hides it, it stays a pixel inside.
// Glass lets it be seen, so it reaches the edge, or that pixel would show what is behind.
// Not with the item of the region, which would miss that the panel moves along with what it is in.
RoundRegion {
    id: root
    required property Item panel
    property bool isPainted: Settings.panelBorder === "accent"
    readonly property int inset: isPainted ? 1 : 0
    left: Math.round(panel.x) + inset
    top: Math.round(panel.y) + inset
    right: left + Math.round(panel.width) - 2 * inset
    bottom: top + Math.round(panel.height) - 2 * inset
    corner: panel.radius - inset
}
