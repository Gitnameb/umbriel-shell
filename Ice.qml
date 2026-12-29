import QtQuick
import QtQuick.Shapes

// The ice on the ground of the freezing rain and drizzle, in the same square as the icons of Glyph.qml. It has no color of
// its own, so what tells it apart is the light: like PanelBorder.qml, it comes from the top left and leaves at the other corner.
Shape {
    id: root
    property int size: 24
    width: 24
    height: 24
    scale: size / 24
    transformOrigin: Item.TopLeft
    preferredRendererType: Shape.CurveRenderer

    component Edge: ShapePath {
        property alias pathData: line.path
        property alias x1: light.x1
        property alias y1: light.y1
        property alias x2: light.x2
        property alias y2: light.y2
        strokeColor: "transparent"
        fillGradient: LinearGradient {
            id: light
            GradientStop { position: 0; color: "#ffffffff" }
            GradientStop { position: 0.28; color: Qt.rgba(1, 1, 1, 0.65) }
            GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.05) }
            GradientStop { position: 0.75; color: Qt.rgba(1, 1, 1, 0.03) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.7) }
        }
        PathSvg { id: line }
    }

    ShapePath {
        strokeColor: "transparent"
        fillColor: Theme.isLight ? Qt.rgba(0.45, 0.48, 0.55, 0.55) : Qt.rgba(0.76, 0.79, 0.84, 0.35)
        PathSvg { path: "M1.6 24L2.6 21.7L6.5 21.1L9.4 21.5L10.6 22.6L9.9 24z M11 24L11.8 22.5L10.7 21.4L14 20.9L15.9 21.1L15.2 22.5L16.2 24z M17.4 24L16.4 22.5L17.1 21.3L18.5 21.5L21.6 21.2L22.6 24z" }
    }
    // Reflections inside.
    ShapePath {
        strokeColor: "transparent"
        fillColor: Qt.rgba(1, 1, 1, 0.2)
        PathSvg { path: "M3.700 21.530L6.500 21.100L5.300 24H2.700z M8 21.310L8.800 21.420L7.400 24H6.700z M12 21.200L14 20.900L12.900 24H11.200L12.200 22.600z M18.500 21.500L20.600 21.300L19.600 24H17.600L18 22.900z" }
    }
    Edge { pathData: "M1.6 24L2.6 21.7L6.5 21.1L9.4 21.5L10.6 22.6L9.9 24z M2.29 23.55L2.91 22.11L6.5 21.55L9.2 21.93L10.05 22.7L9.62 23.55z"; x1: 2.05; y1: 21.1; x2: 3.45; y2: 25.94 }
    Edge { pathData: "M11 24L11.8 22.5L10.7 21.4L14 20.9L15.9 21.1L15.2 22.5L16.2 24z M11.75 23.55L12.35 22.42L11.65 21.71L14.01 21.35L15.21 21.48L14.68 22.53L15.36 23.55z"; x1: 10.97; y1: 20.9; x2: 13.24; y2: 25.36 }
    Edge { pathData: "M17.4 24L16.4 22.5L17.1 21.3L18.5 21.5L21.6 21.2L22.6 24z M17.64 23.55L16.93 22.48L17.34 21.79L18.49 21.95L21.29 21.68L21.96 23.55z"; x1: 16.71; y1: 21.2; x2: 18.48; y2: 25.55 }
}
