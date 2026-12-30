import QtQuick

// A few values to choose one of, in a form, all on sight.
FormBox {
    id: root
    property string label: ""
    // [{ value, name }]
    property var options: []
    property var value
    signal chosen(var value)

    height: flow.y + flow.height + 6
    Text {
        x: 16
        y: 8
        text: root.label
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: 11 }
    }
    Flow {
        id: flow
        x: 8
        y: 26
        width: parent.width - 16
        spacing: 2
        Repeater {
            model: root.options
            ShellButton {
                required property var modelData
                implicitHeight: 32
                padding: 9
                focusable: true
                text: modelData.name
                active: root.value !== undefined && root.value === modelData.value
                border { width: activeFocus ? 2 : active ? 1 : 0; color: Theme.accent }
                onClicked: root.chosen(modelData.value)
            }
        }
    }
}
