import QtQuick

// On and off switch.
Rectangle {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: 36
    implicitHeight: 20
    radius: height / 2
    color: checked ? Theme.accent : Theme.raise(Theme.highlight, 1.2)
    activeFocusOnTab: enabled
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.toggled())

    Rectangle {
        visible: root.activeFocus
        anchors { fill: parent; margins: -3 }
        radius: height / 2
        color: "transparent"
        border { width: 2; color: Theme.accent }
    }
    Rectangle {
        x: root.checked ? parent.width - width - 3 : 3
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        radius: 7
        color: root.checked ? Theme.background : Theme.text
    }
    MouseArea { anchors.fill: parent; onClicked: root.toggled() }
}
