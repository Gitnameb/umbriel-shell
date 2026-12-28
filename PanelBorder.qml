import QtQuick

// Painted edge of a panel, of the bar or of one of its islands: with the accent color, or as if it were glass under a light.
// The subtle one is the plain border of the rectangle that has it.
Item {
    id: root
    property real radius: 0
    // At the edges of the screen, only the side of the windows can be seen.
    property bool isLine: false
    property bool lineIsAtBottom: true
    readonly property bool isGlass: Settings.panelBorder === "glass"
    anchors.fill: parent

    // Not a Shape: its curve renderer sometimes misses the last change of size.
    Loader {
        anchors.fill: parent
        active: root.isGlass && !root.isLine
        sourceComponent: Canvas {
            id: canvas
            // The space between two rounded rectangles, brighter in the corners that face the light.
            function ring(context, inset, thickness, strength) {
                const light = context.createLinearGradient(0, 0, width, height);
                for (const [position, alpha] of [[0, 0.9], [0.3, 0.3], [0.7, 0.2], [1, 0.75]]) {
                    light.addColorStop(position, Qt.rgba(1, 1, 1, alpha * strength));
                }
                context.strokeStyle = light;
                context.lineWidth = thickness;
                const middle = inset + thickness / 2;
                const corner = Math.max(0, root.radius - middle);
                context.beginPath();
                context.roundedRect(middle, middle, width - 2 * middle, height - 2 * middle, corner, corner);
                context.stroke();
            }
            onPaint: {
                const context = getContext("2d");
                context.reset();
                if (width < 8 || height < 8) {
                    return;
                }
                ring(context, 0, 1.2, 1);
                // The thickness of the glass, which fades inwards.
                ring(context, 1.2, 1.3, 0.35);
                ring(context, 2.5, 1.5, 0.15);
            }
            Connections {
                target: root
                function onRadiusChanged() { canvas.requestPaint(); }
            }
        }
    }
    Rectangle {
        visible: Settings.panelBorder === "accent" && !root.isLine
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border { width: 2; color: Theme.accent }
    }
    Rectangle {
        visible: Settings.panelBorder !== "subtle" && root.isLine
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
