import QtQuick
import QtQuick.Shapes

// The shell's own icons, drawn with strokes so they can take any color. They do not depend on the icon theme.
Item {
    id: root
    property string name: ""
    property color color: Theme.text
    // Of the fifth path, such as the sun next to a cloud. Usually all of it is the same.
    property color accentColor: color
    property int size: 18

    readonly property var drawing: Drawings.all[name] ?? []
    // Drawing takes memory, and there are many in tabs that may never be opened. Once seen it stays, for the tab to open at once.
    property bool wasSeen: false
    onVisibleChanged: wasSeen = wasSeen || visible
    Component.onCompleted: wasSeen = wasSeen || visible

    implicitWidth: size
    implicitHeight: size

    component Stroke: ShapePath {
        property alias pathData: line.path
        fillColor: "transparent"
        strokeWidth: 1.9
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathSvg { id: line }
    }
    // Only once it has something to draw: one that starts empty may never show inside a layer, such as with TextShadow.qml.
    Loader {
        active: root.wasSeen && root.drawing.length > 0
        sourceComponent: Shape {
            width: 24
            height: 24
            scale: root.size / 24
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            // Behind the rest, which covers it.
            Stroke { strokeColor: "transparent"; fillColor: Qt.alpha(root.accentColor, root.accentColor.a * 0.75); pathData: root.drawing[5] ?? "" }
            Stroke { strokeColor: "transparent"; fillColor: Qt.alpha(root.color, 0.6); pathData: root.drawing[3] ?? "" }
            Stroke { strokeColor: root.color; pathData: root.drawing[0] ?? "" }
            Stroke { strokeColor: Qt.alpha(root.color, 0.3); pathData: root.drawing[1] ?? "" }
            Stroke { strokeColor: "transparent"; fillColor: root.color; pathData: root.drawing[2] ?? "" }
            Stroke { strokeColor: "transparent"; fillColor: root.accentColor; pathData: root.drawing[4] ?? "" }
        }
    }
}
