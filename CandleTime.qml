import QtQuick
import QtQuick.Shapes

// The time as the number candles of a cake, for the birthdays. They stay still, not to draw the bar all day.
Row {
    id: root
    property string text: ""
    // Where the numbers end.
    property int base: 21
    // One for each number.
    required property var colors
    spacing: 2
    component Flame: Item {
        property real size: 1
        width: 6 * size
        height: 7.5 * size
        Shape {
            anchors.centerIn: parent
            // Its light.
            width: 12; height: 12
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: 6; centerY: 6; focalX: 6; focalY: 6; centerRadius: 6
                    GradientStop { position: 0; color: "#60ffc45e" }
                    GradientStop { position: 1; color: "#00ffc45e" }
                }
                PathAngleArc { centerX: 6; centerY: 6; radiusX: 6; radiusY: 6; sweepAngle: 360 }
            }
        }
        Shape {
            width: 6; height: 7.5
            scale: parent.size
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: "transparent"; fillColor: "#ff9d2e"; PathSvg { path: "M3.200 0c0.300 1.700 2.600 2.800 2.600 4.800a2.800 2.700 0 0 1 -5.600 0c0 -1.800 2.300 -2.600 3 -4.800z" } }
            ShapePath { strokeColor: "transparent"; fillColor: "#fff0a8"; PathSvg { path: "M3.100 3c0.200 0.900 1.300 1.400 1.300 2.500a1.400 1.500 0 0 1 -2.800 0c0 -1 1.200 -1.400 1.500 -2.500z" } }
        }
    }
    Repeater {
        model: root.text.split("")
        Item {
            id: digit
            required property string modelData
            required property int index
            readonly property bool isColon: modelData === ":"
            readonly property bool isFour: modelData === "4"
            readonly property color wax: root.colors[index > 2 ? index - 1 : index]
            width: isColon ? 7 : shape.implicitWidth
            height: root.base
            Text {
                id: shape
                visible: false
                anchors { baseline: parent.top; baselineOffset: root.base }
                text: digit.modelData
                font { family: Theme.fontFamily; pixelSize: 21; weight: Font.Bold }
            }
            component Wax: ShapePath {
                strokeColor: Qt.lighter(digit.wax, 1.25)
                strokeWidth: 1
                joinStyle: ShapePath.RoundJoin
                fillColor: digit.wax
            }
            Shape {
                visible: !digit.isColon && !digit.isFour
                // A path of text starts higher than a text.
                y: shape.y + 3.5
                width: shape.width
                height: shape.height
                preferredRendererType: Shape.CurveRenderer
                Wax { PathText { text: shape.text; font: shape.font } }
            }
            // The one of the letters is two pieces, and where they cross it would be empty. This is the same one in a single piece.
            Shape {
                visible: digit.isFour
                width: shape.width
                height: root.base
                preferredRendererType: Shape.CurveRenderer
                Wax { PathSvg { path: "M1.10 17.44L1.10 14.81L7.90 4.06L12.09 4.06L12.09 14.75L14.12 14.75L14.12 17.44L12.09 17.44L12.09 20.33L8.89 20.33L8.89 17.44zM4.47 14.75L4.47 14.62L8.82 7.73L8.95 7.73L8.95 14.75z" } }
            }
            // The wick.
            Rectangle { visible: !digit.isColon; x: parent.width / 2 - 0.5; y: 4; width: 1; height: 2.5; color: "#6b4a3a" }
            Flame { visible: !digit.isColon; x: parent.width / 2 - 3; y: -2.5 }
            Flame { visible: digit.isColon; size: 0.8; x: 1; y: 7.5 }
            Flame { visible: digit.isColon; size: 0.8; x: 1; y: 15 }
        }
    }
}
