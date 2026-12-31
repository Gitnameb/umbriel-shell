import QtQuick
import QtQuick.Shapes

// A piece of the bar of a disk: what is full, and in the same color but dimmer what is free.
Rectangle {
    id: root
    // "open", "closed" (nobody knows how full it is until it is mounted), "none" (nothing uses it) or "plain".
    property string look: "open"
    property color tone: Theme.accent
    property real used: 0
    height: 12
    radius: 3
    clip: true
    color: look === "none" ? "transparent" : look === "plain" ? tone : Qt.alpha(tone, look === "closed" ? 0.12 : 0.3)
    border { width: look === "none" ? 1 : 0; color: Theme.mutedText }
    Rectangle { visible: root.look === "open" && root.used > 0; width: Math.max(3, root.width * root.used); height: root.height; radius: root.radius; color: root.tone }
    Loader {
        active: root.look === "closed"
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Qt.alpha(root.tone, 0.75)
                strokeWidth: 2.5
                fillColor: "transparent"
                PathSvg {
                    path: {
                        let lines = "";
                        for (let x = 0; x < root.width + root.height; x += 8) {
                            lines += `M${x} -1L${x - root.height * 0.7} ${root.height + 1}`;
                        }
                        return lines;
                    }
                }
            }
        }
    }
}
