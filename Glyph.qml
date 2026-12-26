import QtQuick
import QtQuick.Shapes

// The shell's own icons, drawn with strokes so they can take any color. They do not depend on the icon theme.
Item {
    id: root
    property string name: ""
    property color color: Theme.text
    property int size: 18

    readonly property string speaker: "M3.5 9.5h3.5l5-4.5v14l-5-4.5h-3.5z"
    readonly property string microphone: "M12 3a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0v-5a3 3 0 0 1 3-3z M6 11a6 6 0 0 0 12 0 M12 17v4"
    readonly property string bell: "M6 10a6 6 0 0 1 12 0c0 5 2 6.5 2 6.5h-16s2 -1.5 2 -6.5z M10 20.2a2.3 2.3 0 0 0 4 0"
    readonly property string slash: " M4 4l16 16"
    readonly property var waves: ["M12 19h0.01", "M8.8 15.4a4.5 4.5 0 0 1 6.4 0", "M5.8 12a8.8 8.8 0 0 1 12.4 0", "M2.8 8.6a13 13 0 0 1 18.4 0"]
    // Each icon: the part in full color and, optionally, the dimmed part.
    readonly property var drawings: ({
        "volume-0": [speaker],
        "volume-1": [speaker + " M15.5 9.2a4 4 0 0 1 0 5.6"],
        "volume-2": [speaker + " M15.5 9.2a4 4 0 0 1 0 5.6 M18.3 6.4a8 8 0 0 1 0 11.2"],
        "volume-off": [speaker + " M16 9.5l5 5 M21 9.5l-5 5"],
        "microphone": [microphone],
        "microphone-off": [microphone + slash],
        "wifi-0": [waves[0], waves.slice(1).join(" ")],
        "wifi-1": [waves.slice(0, 2).join(" "), waves.slice(2).join(" ")],
        "wifi-2": [waves.slice(0, 3).join(" "), waves[3]],
        "wifi-3": [waves.join(" ")],
        "wifi-off": [waves.join(" ") + slash],
        "ethernet": ["M3.5 5h17v14h-4v-3h-9v3h-4z M8 5v4 M12 5v4 M16 5v4"],
        "bluetooth": ["M7 7.5l10 9l-5 4.5v-18l5 4.5l-10 9"],
        "apps": ["M4.5 4.5h5.5v5.5h-5.5z M14 4.5h5.5v5.5h-5.5z M4.5 14h5.5v5.5h-5.5z M14 14h5.5v5.5h-5.5z"],
        "calendar": ["M4.5 6h15v13.5h-15z M4.5 10.5h15 M8.5 3.5v4 M15.5 3.5v4"],
        "bell": [bell],
        "bell-off": [bell + slash],
        "close": ["M7 7l10 10 M17 7l-10 10"],
        "log-out": ["M14 4h-8v16h8 M10.5 12h9.5 M16.5 8.5l3.5 3.5l-3.5 3.5"],
        "restart": ["M19.5 12a7.5 7.5 0 1 1 -2.2 -5.3l2.2 2.2 M19.5 4v4.9h-4.9"],
        "power": ["M12 3v8 M7 6.2a8 8 0 1 0 10 0"],
        "chevron-down": ["M6 9.5l6 6l6-6"],
        "chevron-up": ["M6 14.5l6-6l6 6"],
        "chevron-left": ["M14.5 6l-6 6l6 6"],
        "chevron-right": ["M9.5 6l6 6l-6 6"],
        "sun": ["M12 8a4 4 0 1 1 0 8a4 4 0 0 1 0 -8 M12 2.5v2 M12 19.5v2 M2.5 12h2 M19.5 12h2 M5.3 5.3l1.4 1.4 M17.3 17.3l1.4 1.4 M5.3 18.7l1.4 -1.4 M17.3 6.7l1.4 -1.4"],
        "bolt": ["M13 3l-8 11h6l-1 7l8 -11h-6z"],
        "lock": ["M6 11h12v9h-12z M8.5 11v-3a3.5 3.5 0 0 1 7 0v3"]
    })
    readonly property var drawing: drawings[name] ?? []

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
    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        Stroke { strokeColor: root.color; pathData: root.drawing[0] ?? "" }
        Stroke { strokeColor: Qt.alpha(root.color, 0.3); pathData: root.drawing[1] ?? "" }
    }
}
