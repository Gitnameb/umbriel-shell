import QtQuick

// Row that chooses one of a few values, each with its icon. The one in use is said below the title.
Rectangle {
    id: root
    property string title: ""
    // [{ value, glyph, name }]; the value can be undefined.
    property var options: []
    property var value
    property bool first: true
    property bool last: true
    signal chosen(var value)

    implicitHeight: 50
    color: Theme.surface
    topLeftRadius: first ? 14 : 4
    topRightRadius: topLeftRadius
    bottomLeftRadius: last ? 14 : 4
    bottomRightRadius: bottomLeftRadius

    Column {
        anchors { left: parent.left; leftMargin: 16; right: buttons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 1
        Text {
            width: parent.width
            text: root.title
            elide: Text.ElideRight
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
        Text {
            width: parent.width
            text: root.options.find(o => o.value === root.value)?.name ?? ""
            elide: Text.ElideRight
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 11 }
        }
    }
    Row {
        id: buttons
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        Repeater {
            model: root.options
            IconButton {
                id: button
                required property var modelData
                glyph: modelData.glyph
                isChosen: root.value === modelData.value
                tint: isChosen ? Theme.background : Theme.mutedText
                onClicked: root.chosen(modelData.value)
                Tooltip { anchorItem: button; visible: button.hovered; text: button.modelData.name }
            }
        }
    }
}
