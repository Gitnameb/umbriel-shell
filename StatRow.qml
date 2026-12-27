import QtQuick

// A measure: name, value and, if it has a limit, how much of it is taken.
Rectangle {
    id: root
    property string label: ""
    property string value: ""
    property color valueColor: Theme.text
    // From 0 to 1; negative without a limit.
    property real fraction: -1
    property bool first: true
    property bool last: true
    // Whether it leads to a page.
    property bool hasPage: false
    // What a click does.
    property string endGlyph: "chevron-right"
    signal clicked()

    implicitHeight: fraction < 0 ? 38 : 50
    color: hasPage && mouse.containsMouse ? Theme.highlight : Theme.surface
    topLeftRadius: first ? 14 : 4
    topRightRadius: topLeftRadius
    bottomLeftRadius: last ? 14 : 4
    bottomRightRadius: bottomLeftRadius

    MouseArea { id: mouse; enabled: root.hasPage; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
    Text {
        id: labelText
        x: 14
        y: 11
        text: root.label
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    Text {
        anchors { left: labelText.right; leftMargin: 12; right: parent.right; rightMargin: root.hasPage ? 32 : 14 }
        y: 11
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.value
        color: root.valueColor
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    Glyph {
        visible: root.hasPage
        anchors { right: parent.right; rightMargin: 10 }
        y: 11
        size: 16
        name: root.endGlyph
        color: Theme.mutedText
    }
    Rectangle {
        visible: root.fraction >= 0
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14; bottomMargin: 11 }
        height: 4
        radius: 2
        color: Theme.highlight
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.fraction))
            height: parent.height
            radius: 2
            color: root.valueColor === Theme.text ? Theme.accent : root.valueColor
        }
    }
}
