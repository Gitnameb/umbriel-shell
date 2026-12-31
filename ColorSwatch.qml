import QtQuick
import QtQuick.Shapes

// Round color to choose from. The chosen one has a ring around.
Item {
    id: root
    property color swatch
    property bool chosen: false
    property color ring: swatch
    // For any other color.
    property bool isRainbow: false
    // For what is not a color of its own.
    property string glyph: ""
    property color ink: Theme.text
    readonly property alias hovered: mouse.containsMouse
    signal clicked()

    implicitWidth: 32
    implicitHeight: 32
    activeFocusOnTab: true
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked())

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border { width: 2; color: root.chosen ? root.ring : root.activeFocus ? Theme.text : "transparent" }
    }
    Rectangle {
        anchors.centerIn: parent
        width: root.chosen ? 22 : mouse.containsMouse ? 28 : 26
        height: width
        radius: width / 2
        color: root.isRainbow ? "transparent" : root.swatch
        Loader {
            active: root.isRainbow
            anchors.fill: parent
            sourceComponent: Shape {
                id: wheel
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillGradient: ConicalGradient {
                        centerX: wheel.width / 2
                        centerY: wheel.height / 2
                        GradientStop { position: 0; color: "#ff6b6b" }
                        GradientStop { position: 1 / 6; color: "#ffd54a" }
                        GradientStop { position: 2 / 6; color: "#5ddb6e" }
                        GradientStop { position: 3 / 6; color: "#4fd8e0" }
                        GradientStop { position: 4 / 6; color: "#6b8cff" }
                        GradientStop { position: 5 / 6; color: "#e878f0" }
                        GradientStop { position: 1; color: "#ff6b6b" }
                    }
                    PathAngleArc { centerX: wheel.width / 2; centerY: wheel.height / 2; radiusX: wheel.width / 2; radiusY: wheel.height / 2; startAngle: 0; sweepAngle: 360 }
                }
            }
        }
        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }
    Glyph {
        visible: root.glyph !== ""
        anchors.centerIn: parent
        size: 16
        name: root.glyph
        color: root.ink
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
