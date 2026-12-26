import QtQuick

// Name of a list with the switch that turns the whole thing on and off.
Item {
    id: root
    property string title: ""
    property alias checked: toggle.checked
    signal toggled()

    implicitHeight: 32
    Text {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.DemiBold }
    }
    ToggleSwitch {
        id: toggle
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        onToggled: root.toggled()
    }
}
