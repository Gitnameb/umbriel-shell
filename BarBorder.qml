import QtQuick
import QtQuick.Shapes

// Painted edge of the bar, or of one of its islands: with the accent color, or as if it were glass under a light.
// The subtle one is the plain border of the rectangle that has it.
Item {
    id: root
    property real radius: 0
    // At the edges of the screen, only the side of the windows can be seen.
    property bool isLine: false
    property bool lineIsAtBottom: true
    readonly property bool isGlass: Settings.barBorder === "glass"
    anchors.fill: parent

    // The space between two rounded rectangles, brighter in the corners that face the light.
    component Ring: ShapePath {
        id: ring
        property real inset: 0
        property real thickness: 1
        property real strength: 1
        readonly property real innerInset: inset + thickness
        strokeColor: "transparent"
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill
        fillGradient: LinearGradient {
            x1: 0; y1: 0
            x2: root.width; y2: root.height
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.9 * ring.strength) }
            GradientStop { position: 0.3; color: Qt.rgba(1, 1, 1, 0.3 * ring.strength) }
            GradientStop { position: 0.7; color: Qt.rgba(1, 1, 1, 0.2 * ring.strength) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.75 * ring.strength) }
        }
        PathRectangle { x: ring.inset; y: ring.inset; width: root.width - 2 * x; height: root.height - 2 * y; radius: root.radius - ring.inset }
        PathRectangle { x: ring.innerInset; y: ring.innerInset; width: root.width - 2 * x; height: root.height - 2 * y; radius: root.radius - ring.innerInset }
    }
    Loader {
        anchors.fill: parent
        active: root.isGlass && !root.isLine && root.width > 0
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            Ring { thickness: 1.2 }
            // The thickness of the glass, which fades inwards.
            Ring { inset: 1.2; thickness: 1.3; strength: 0.35 }
            Ring { inset: 2.5; thickness: 1.5; strength: 0.15 }
        }
    }
    Rectangle {
        visible: Settings.barBorder === "accent" && !root.isLine
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border { width: 2; color: Theme.accent }
    }
    Rectangle {
        visible: Settings.barBorder !== "subtle" && root.isLine
        y: root.lineIsAtBottom ? parent.height - height : 0
        width: parent.width
        height: root.isGlass ? 1 : 2
        color: Theme.accent
        gradient: root.isGlass ? light : null
        Gradient {
            id: light
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.8) }
            GradientStop { position: 0.3; color: Qt.rgba(1, 1, 1, 0.3) }
            GradientStop { position: 0.7; color: Qt.rgba(1, 1, 1, 0.2) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.65) }
        }
    }
}
